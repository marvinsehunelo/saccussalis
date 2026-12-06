<?php
/**
 * hold.php - SACCUSSALIS VERSION
 * Place, release, and debit holds on account or wallet funds
 * 
 * FIXED: Only sets account_id OR wallet_id based on asset_type, never both
 * UPDATED: Added CARD support for holds (cards link to accounts)
 * SECURITY: every action (place, release, debit) needs a request signed with a certificate
 *           issued by the VouchMorph CA, and on the HOLD_ALLOWED_SIGNERS list when that is set.
 *           The check runs before anything is read or changed. A place needs a reference.
 */

// db.php is loaded only after the caller is verified (below), so an unsigned request does not
// even open a database connection.
require_once __DIR__ . '/../../helpers/crypto.php';
require_once __DIR__ . '/../../helpers/signed_request.php';

header("Content-Type: application/json");

$input = json_decode(file_get_contents("php://input"), true);
if (!is_array($input) || !$input) {
    $input = $_POST;
}

if (empty($input)) {
    echo json_encode([
        "status" => "ERROR",
        "hold_placed" => false,
        "message" => "No input data received"
    ]);
    exit;
}

// The body can carry a certificate and a customer's PIN, so only its shape is logged.
error_log("HOLD: request received: " . request_shape_for_log($input));

// ============================================================
// WHO IS CALLING - REQUIRED FOR EVERY ACTION, BEFORE ANYTHING ELSE
// ============================================================
// Same certificate check as notify_debit.php. It fails closed: no certificate, no signature,
// a certificate the CA did not issue, a signature that does not match the body, or an error
// while checking all end here, before the database is touched.
$callerCheck = verify_signed_caller($input);
if (!$callerCheck['verified']) {
    // A good signature from a certificate that is not on HOLD_ALLOWED_SIGNERS gets 403 and is
    // told only that it is not allowed; anything else that fails gets 401.
    $notAllowed = $callerCheck['not_allowed'];
    error_log("HOLD: REFUSED - " . $callerCheck['message']
        . ($notAllowed ? " (signer: " . $callerCheck['signer'] . ")" : "")
        . " (claimed requester: " . $callerCheck['requester'] . ")");
    http_response_code($notAllowed ? 403 : 401);
    echo json_encode([
        "status" => "ERROR",
        "error" => $notAllowed ? "FORBIDDEN" : "UNAUTHORIZED",
        "hold_placed" => false,
        "released" => false,
        "debited" => false,
        "message" => $callerCheck['message']
    ]);
    exit;
}
error_log("HOLD: request verified by certificate (signer: " . $callerCheck['signer']
    . ", claimed requester: " . $callerCheck['requester'] . ")");

require_once __DIR__ . '/../../db.php';

$rawAction = $input['action'] ?? 'PLACE_HOLD';
$action = is_string($rawAction) ? strtoupper(trim($rawAction)) : '';
$isPlaceAction = in_array($action, ['HOLD', 'PLACE', 'PLACE_HOLD']);
$isReleaseAction = in_array($action, ['RELEASE', 'RELEASE_HOLD', 'UNHOLD']);
$isDebitAction = in_array($action, ['DEBIT', 'DEBIT_HOLD', 'DEBIT_FUNDS']);

if (!$isPlaceAction && !$isReleaseAction && !$isDebitAction) {
    error_log("HOLD: Unsupported action: {$action}");
    echo json_encode([
        "status" => "ERROR",
        "hold_placed" => false,
        "message" => "Unsupported action: {$action}"
    ]);
    exit;
}

// ============================================================
// VALIDATE REQUIRED FIELDS - different per action.
// ============================================================
if ($isPlaceAction) {
    // reference is required: without one each call made a new reference, so replaying a signed
    // place reserved the money again.
    $required = ['action', 'amount', 'asset_type', 'reference'];
    foreach ($required as $field) {
        if (empty($input[$field])) {
            echo json_encode([
                "status" => "ERROR",
                "hold_placed" => false,
                "message" => "Missing required field: {$field}"
            ]);
            exit;
        }
    }
    if (!is_string($input['reference']) && !is_int($input['reference'])) {
        echo json_encode([
            "status" => "ERROR",
            "hold_placed" => false,
            "message" => "Invalid reference"
        ]);
        exit;
    }
    // A negative amount would lower held_balance and so free money that is held elsewhere.
    $rawAmount = $input['amount'];
    if (!is_numeric($rawAmount) || !is_finite((float)$rawAmount) || (float)$rawAmount <= 0) {
        echo json_encode([
            "status" => "ERROR",
            "hold_placed" => false,
            "message" => "Invalid amount: must be a number greater than zero"
        ]);
        exit;
    }
} else {
    $targetHoldReference = $input['hold_reference'] ?? $input['reference'] ?? null;
    if (empty($targetHoldReference)) {
        echo json_encode([
            "status" => "ERROR",
            "message" => "Missing required field: hold_reference"
        ]);
        exit;
    }
}

$amount = (float)($input['amount'] ?? 0);
$assetType = is_string($input['asset_type'] ?? 'ACCOUNT') ? strtoupper($input['asset_type'] ?? 'ACCOUNT') : '';
$holdReason = $input['hold_reason'] ?? 'PENDING_SWAP';
$holdReference = (string)($input['reference'] ?? '');
$expiry = $input['expiry'] ?? date('Y-m-d H:i:s', strtotime('+24 hours'));
$requester = $input['requester'] ?? 'VOUCHMORPH';
$destinationInstitution = $input['destination_institution'] ?? null;

$identifier = $input['source_identifier'] ??
              $input['phone'] ??
              $input['account_number'] ??
              $input['wallet_phone'] ??
              $input['email'] ??
              $input['national_id'] ??
              null;

try {
    if (!isset($pdo) || !($pdo instanceof PDO)) {
        throw new Exception("Database connection failed");
    }

    // ================================================================
    // RELEASE_HOLD - un-reserve funds against an existing hold.
    // ================================================================
    if ($isReleaseAction) {
        $pdo->beginTransaction();
        try {
            $stmt = $pdo->prepare("
                SELECT id, account_id, wallet_id, amount, asset_type, status
                FROM financial_holds
                WHERE hold_reference = :ref
                LIMIT 1
                FOR UPDATE
            ");
            $stmt->execute([':ref' => $targetHoldReference]);
            $hold = $stmt->fetch(PDO::FETCH_ASSOC);

            if (!$hold) {
                $pdo->rollBack();
                error_log("HOLD: RELEASE - no hold found for reference {$targetHoldReference}");
                echo json_encode([
                    "status" => "ERROR",
                    "released" => false,
                    "hold_status" => "NOT_FOUND",
                    "hold_reference" => $targetHoldReference,
                    "message" => "No hold found for reference: {$targetHoldReference}"
                ]);
                exit;
            }

            if (!in_array($hold['status'], ['ACTIVE', 'HELD'], true)) {
                $pdo->rollBack();
                // Asking again is harmless (2026-10-15): a hold already
                // released or expired is reported as released, so the
                // caller stops asking; a debited one says so plainly.
                $state = strtoupper((string)$hold['status']);
                $freed = in_array($state, ['RELEASED', 'EXPIRED', 'CANCELLED'], true);
                error_log("HOLD: RELEASE - hold {$targetHoldReference} is not in a releasable state (status: {$hold['status']})");
                echo json_encode([
                    "status" => $freed ? "SUCCESS" : "ERROR",
                    "released" => $freed,
                    "already_released" => $freed,
                    "hold_status" => $state,
                    "hold_reference" => $targetHoldReference,
                    "message" => $freed ? "Hold already released (status: {$hold['status']})" : "Hold is not active (status: {$hold['status']})"
                ]);
                exit;
            }

            $holdAmount = (float)$hold['amount'];

            // EDIT 1: CARD holds settle against the linked account's balance —
            // same accounts table update as a plain ACCOUNT hold, since
            // a card carries no balance of its own.
            if (($hold['asset_type'] === 'ACCOUNT' || $hold['asset_type'] === 'CARD') && $hold['account_id']) {
                $stmt = $pdo->prepare("
                    UPDATE accounts
                    SET held_balance = GREATEST(0, COALESCE(held_balance, 0) - :amount)
                    WHERE account_id = :account_id
                ");
                $stmt->execute([':amount' => $holdAmount, ':account_id' => $hold['account_id']]);
            } elseif ($hold['asset_type'] === 'WALLET' && $hold['wallet_id']) {
                $stmt = $pdo->prepare("
                    UPDATE wallets
                    SET held_balance = GREATEST(0, COALESCE(held_balance, 0) - :amount)
                    WHERE wallet_id = :wallet_id
                ");
                $stmt->execute([':amount' => $holdAmount, ':wallet_id' => $hold['wallet_id']]);
            } else {
                $pdo->rollBack();
                throw new Exception("Hold {$targetHoldReference} has no valid account_id/wallet_id to release against");
            }

            $stmt = $pdo->prepare("UPDATE financial_holds SET status = 'RELEASED' WHERE id = :id");
            $stmt->execute([':id' => $hold['id']]);

            $pdo->commit();

            error_log("HOLD: RELEASED hold_reference={$targetHoldReference}, amount={$holdAmount}");

            $responsePayload = [
                "status" => "SUCCESS",
                "released" => true,
                "hold_placed" => false,
                "hold_reference" => $targetHoldReference,
                "amount" => $holdAmount,
                "asset_type" => $hold['asset_type'],
                "message" => "Hold released successfully"
            ];
            send_signed_response($responsePayload);

        } catch (PDOException $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            error_log("HOLD: RELEASE PDO ERROR: " . $e->getMessage());
            echo json_encode([
                "status" => "ERROR",
                "released" => false,
                "message" => "Database error: " . $e->getMessage()
            ]);
        }
        exit;
    }

    // ================================================================
    // DEBIT - finalize an existing hold.
    // ================================================================
    if ($isDebitAction) {
        $pdo->beginTransaction();
        try {
            $stmt = $pdo->prepare("
                SELECT id, account_id, wallet_id, amount, asset_type, status
                FROM financial_holds
                WHERE hold_reference = :ref
                LIMIT 1
                FOR UPDATE
            ");
            $stmt->execute([':ref' => $targetHoldReference]);
            $hold = $stmt->fetch(PDO::FETCH_ASSOC);

            if (!$hold) {
                $pdo->rollBack();
                error_log("HOLD: DEBIT - no hold found for reference {$targetHoldReference}");
                echo json_encode([
                    "status" => "ERROR",
                    "debited" => false,
                    "message" => "No hold found for reference: {$targetHoldReference}"
                ]);
                exit;
            }

            if (!in_array($hold['status'], ['ACTIVE', 'HELD'], true)) {
                $pdo->rollBack();
                error_log("HOLD: DEBIT - hold {$targetHoldReference} is not in a debitable state (status: {$hold['status']})");
                echo json_encode([
                    "status" => "ERROR",
                    "debited" => false,
                    "message" => "Hold is not active (status: {$hold['status']})"
                ]);
                exit;
            }

            $holdAmount = (float)$hold['amount'];

            // EDIT 2: CARD holds debit against the linked account's balance —
            // same accounts table update as a plain ACCOUNT hold.
            if (($hold['asset_type'] === 'ACCOUNT' || $hold['asset_type'] === 'CARD') && $hold['account_id']) {
                $stmt = $pdo->prepare("
                    UPDATE accounts
                    SET balance = balance - :amount,
                        held_balance = GREATEST(0, COALESCE(held_balance, 0) - :amount2)
                    WHERE account_id = :account_id
                    AND balance >= :amount3
                    RETURNING balance
                ");
                $stmt->execute([
                    ':amount' => $holdAmount,
                    ':amount2' => $holdAmount,
                    ':amount3' => $holdAmount,
                    ':account_id' => $hold['account_id']
                ]);
                $updated = $stmt->fetch(PDO::FETCH_ASSOC);
                if (!$updated) {
                    $pdo->rollBack();
                    throw new Exception("Insufficient balance to debit account {$hold['account_id']}");
                }
            } elseif ($hold['asset_type'] === 'WALLET' && $hold['wallet_id']) {
                $stmt = $pdo->prepare("
                    UPDATE wallets
                    SET balance = balance - :amount,
                        held_balance = GREATEST(0, COALESCE(held_balance, 0) - :amount2)
                    WHERE wallet_id = :wallet_id
                    AND balance >= :amount3
                    RETURNING balance
                ");
                $stmt->execute([
                    ':amount' => $holdAmount,
                    ':amount2' => $holdAmount,
                    ':amount3' => $holdAmount,
                    ':wallet_id' => $hold['wallet_id']
                ]);
                $updated = $stmt->fetch(PDO::FETCH_ASSOC);
                if (!$updated) {
                    $pdo->rollBack();
                    throw new Exception("Insufficient balance to debit wallet {$hold['wallet_id']}");
                }
            } else {
                $pdo->rollBack();
                throw new Exception("Hold {$targetHoldReference} has no valid account_id/wallet_id to debit against");
            }

            $stmt = $pdo->prepare("UPDATE financial_holds SET status = 'DEBITED' WHERE id = :id");
            $stmt->execute([':id' => $hold['id']]);

            $pdo->commit();

            error_log("HOLD: DEBITED hold_reference={$targetHoldReference}, amount={$holdAmount}");

            $responsePayload = [
                "status" => "SUCCESS",
                "debited" => true,
                "hold_reference" => $targetHoldReference,
                "amount" => $holdAmount,
                "asset_type" => $hold['asset_type'],
                "total_balance" => floatval($updated['balance']),
                "message" => "Hold debited successfully"
            ];
            send_signed_response($responsePayload);

        } catch (PDOException $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            error_log("HOLD: DEBIT PDO ERROR: " . $e->getMessage());
            echo json_encode([
                "status" => "ERROR",
                "debited" => false,
                "message" => "Database error: " . $e->getMessage()
            ]);
        }
        exit;
    }

    // ================================================================
    // PLACE_HOLD - ONLY sets the relevant ID based on asset_type
    // ================================================================
    if (!$identifier) {
        echo json_encode([
            "status" => "ERROR",
            "hold_placed" => false,
            "message" => "No identifier provided. Required: source_identifier, phone, account_number, or wallet_phone"
        ]);
        exit;
    }

    error_log("HOLD: assetType={$assetType}, identifier={$identifier}, amount={$amount}, action={$action}");

    $dupCheck = $pdo->prepare("SELECT 1 FROM financial_holds WHERE hold_reference = :ref LIMIT 1");
    $dupCheck->execute([':ref' => $holdReference]);
    if ($dupCheck->fetchColumn()) {
        error_log("HOLD: Duplicate hold_reference rejected before any balance change: {$holdReference}");
        echo json_encode([
            "status" => "ERROR",
            "hold_placed" => false,
            "message" => "Duplicate hold_reference: {$holdReference} already exists"
        ]);
        exit;
    }

    if ($assetType === 'ACCOUNT') {
        error_log("HOLD: Processing ACCOUNT hold for: {$identifier}");

        $stmt = $pdo->prepare("
            SELECT
                a.account_id, a.account_number, a.account_type, a.currency,
                a.balance, a.held_balance, a.is_frozen, a.created_at,
                u.full_name, u.kyc_status
            FROM accounts a
            LEFT JOIN users u ON a.user_id = u.user_id
            WHERE a.account_number = :identifier
               OR a.account_id = :identifier_id
            LIMIT 1
        ");
        $stmt->execute([
            ':identifier' => $identifier,
            ':identifier_id' => is_numeric($identifier) ? (int)$identifier : 0
        ]);
        $account = $stmt->fetch(PDO::FETCH_ASSOC);

        if (!$account) {
            error_log("HOLD: Account not found: {$identifier}");
            echo json_encode([
                "status" => "ERROR",
                "hold_placed" => false,
                "message" => "Account not found: {$identifier}"
            ]);
            exit;
        }

        $accountId = $account['account_id'];
        $balance = (float)$account['balance'];
        $heldBalance = (float)($account['held_balance'] ?? 0);
        $availableBalance = $balance - $heldBalance;

        error_log("Account found: ID={$accountId}, Balance={$balance}, Held={$heldBalance}, Available={$availableBalance}");

        if (!empty($account['is_frozen']) && $account['is_frozen'] == true) {
            echo json_encode(["status" => "ERROR", "hold_placed" => false, "message" => "Account is frozen"]);
            exit;
        }

        if ($availableBalance < $amount) {
            echo json_encode([
                "status" => "ERROR",
                "hold_placed" => false,
                "message" => "Insufficient balance. Available: {$availableBalance}, Required: {$amount}"
            ]);
            exit;
        }

        $pdo->beginTransaction();
        try {
            $stmt = $pdo->prepare("
                UPDATE accounts
                SET held_balance = COALESCE(held_balance, 0) + :amount
                WHERE account_id = :account_id
                  AND balance - COALESCE(held_balance, 0) >= :needed
            ");
            $stmt->execute([':amount' => $amount, ':needed' => $amount, ':account_id' => $accountId]);
            // The check and the reservation are one statement, so two holds placed at the
            // same moment cannot both pass on the balance read above.
            if ($stmt->rowCount() === 0) {
                $pdo->rollBack();
                echo json_encode([
                    "status" => "ERROR",
                    "hold_placed" => false,
                    "message" => "Insufficient balance. Required: {$amount}"
                ]);
                exit;
            }

            error_log("Account held_balance updated: account_id={$accountId}, amount={$amount}");

            // ============================================================
            // FIX: For ACCOUNT, set account_id only, wallet_id = NULL
            // ============================================================
            $stmt = $pdo->prepare("
                INSERT INTO financial_holds
                (account_id, wallet_id, amount, hold_reference, session_id, status, expires_at, created_at, asset_type, requester, foreign_bank)
                VALUES
                (:account_id, NULL, :amount, :hold_reference, :session_id, 'ACTIVE', :expires_at, NOW(), 'ACCOUNT', :requester, :foreign_bank)
            ");
            $stmt->execute([
                ':account_id' => $accountId,
                ':amount' => $amount,
                ':hold_reference' => $holdReference,
                ':session_id' => $holdReference,
                ':expires_at' => $expiry,
                ':requester' => $requester,
                ':foreign_bank' => $destinationInstitution
            ]);

            $holdId = $pdo->lastInsertId();
            $pdo->commit();

            error_log("ACCOUNT hold placed successfully: hold_id={$holdId}, account_id={$accountId}, reference={$holdReference}");

        } catch (PDOException $e) {
            $pdo->rollBack();
            error_log("HOLD: PLACE transaction rolled back for account_id={$accountId}, reference={$holdReference}: " . $e->getMessage());
            echo json_encode(["status" => "ERROR", "hold_placed" => false, "message" => "Database error: " . $e->getMessage()]);
            exit;
        }

        $responsePayload = [
            "status" => "SUCCESS",
            "hold_placed" => true,
            "hold_reference" => $holdReference,
            "session_id" => $holdReference,
            "hold_id" => $holdId,
            "asset_type" => "ACCOUNT",
            "account_id" => $accountId,
            "amount" => $amount,
            "available_balance" => $availableBalance - $amount,
            "message" => "Hold placed successfully on ACCOUNT",
            "requester" => $requester
        ];
        send_signed_response($responsePayload);

    } elseif ($assetType === 'WALLET' || $assetType === 'BANK-WALLET') {
        error_log("HOLD: Processing WALLET hold for: {$identifier}");

        $stmt = $pdo->prepare("
            SELECT
                w.wallet_id, w.user_id, w.phone, w.wallet_type, w.currency,
                w.balance, w.held_balance, w.is_frozen, w.status,
                u.full_name, u.kyc_status
            FROM wallets w
            LEFT JOIN users u ON w.user_id = u.user_id
            WHERE w.phone = :identifier
               OR w.wallet_id = :identifier_id
               OR u.email = :identifier
            LIMIT 1
        ");
        $stmt->execute([
            ':identifier' => $identifier,
            ':identifier_id' => is_numeric($identifier) ? (int)$identifier : 0
        ]);
        $wallet = $stmt->fetch(PDO::FETCH_ASSOC);

        if (!$wallet) {
            error_log("HOLD: Wallet not found: {$identifier}");
            echo json_encode(["status" => "ERROR", "hold_placed" => false, "message" => "Wallet not found: {$identifier}"]);
            exit;
        }

        $walletId = $wallet['wallet_id'];
        $balance = (float)$wallet['balance'];
        $heldBalance = (float)($wallet['held_balance'] ?? 0);
        $availableBalance = $balance - $heldBalance;

        error_log("Wallet found: ID={$walletId}, Balance={$balance}, Held={$heldBalance}, Available={$availableBalance}");

        if (!empty($wallet['is_frozen']) && $wallet['is_frozen'] == true) {
            echo json_encode(["status" => "ERROR", "hold_placed" => false, "message" => "Wallet is frozen"]);
            exit;
        }

        if (isset($wallet['status']) && $wallet['status'] !== 'active') {
            echo json_encode(["status" => "ERROR", "hold_placed" => false, "message" => "Wallet is not active (status: {$wallet['status']})"]);
            exit;
        }

        if ($availableBalance < $amount) {
            echo json_encode([
                "status" => "ERROR",
                "hold_placed" => false,
                "message" => "Insufficient balance. Available: {$availableBalance}, Required: {$amount}"
            ]);
            exit;
        }

        $pdo->beginTransaction();
        try {
            $stmt = $pdo->prepare("
                UPDATE wallets
                SET held_balance = COALESCE(held_balance, 0) + :amount
                WHERE wallet_id = :wallet_id
                  AND balance - COALESCE(held_balance, 0) >= :needed
            ");
            $stmt->execute([':amount' => $amount, ':needed' => $amount, ':wallet_id' => $walletId]);
            // The check and the reservation are one statement, so two holds placed at the
            // same moment cannot both pass on the balance read above.
            if ($stmt->rowCount() === 0) {
                $pdo->rollBack();
                echo json_encode([
                    "status" => "ERROR",
                    "hold_placed" => false,
                    "message" => "Insufficient balance. Required: {$amount}"
                ]);
                exit;
            }

            error_log("Wallet held_balance updated: wallet_id={$walletId}, amount={$amount}");

            // ============================================================
            // FIX: For WALLET, set wallet_id only, account_id = NULL
            // ============================================================
            $stmt = $pdo->prepare("
                INSERT INTO financial_holds
                (wallet_id, account_id, amount, hold_reference, session_id, status, expires_at, created_at, asset_type, requester, foreign_bank)
                VALUES
                (:wallet_id, NULL, :amount, :hold_reference, :session_id, 'ACTIVE', :expires_at, NOW(), 'WALLET', :requester, :foreign_bank)
            ");
            $stmt->execute([
                ':wallet_id' => $walletId,
                ':amount' => $amount,
                ':hold_reference' => $holdReference,
                ':session_id' => $holdReference,
                ':expires_at' => $expiry,
                ':requester' => $requester,
                ':foreign_bank' => $destinationInstitution
            ]);

            $holdId = $pdo->lastInsertId();
            $pdo->commit();

            error_log("WALLET hold placed successfully: hold_id={$holdId}, wallet_id={$walletId}, reference={$holdReference}");

        } catch (PDOException $e) {
            $pdo->rollBack();
            error_log("HOLD: PLACE transaction rolled back for wallet_id={$walletId}, reference={$holdReference}: " . $e->getMessage());
            echo json_encode(["status" => "ERROR", "hold_placed" => false, "message" => "Database error: " . $e->getMessage()]);
            exit;
        }

        $responsePayload = [
            "status" => "SUCCESS",
            "hold_placed" => true,
            "hold_reference" => $holdReference,
            "session_id" => $holdReference,
            "hold_id" => $holdId,
            "asset_type" => "WALLET",
            "wallet_id" => $walletId,
            "amount" => $amount,
            "available_balance" => $availableBalance - $amount,
            "message" => "Hold placed successfully on WALLET",
            "requester" => $requester
        ];
        send_signed_response($responsePayload);

    // ================================================================
    // EDIT 3: CARD branch - new asset_type support for holds
    // ================================================================
    } elseif ($assetType === 'CARD') {
        error_log("HOLD: Processing CARD hold for: " . substr($identifier ?? '', -4));

        if (!$identifier) {
            echo json_encode([
                "status" => "ERROR",
                "hold_placed" => false,
                "message" => "No card_number/source_identifier provided for CARD hold"
            ]);
            exit;
        }

        // Card carries no balance of its own — look it up, then check
        // and update the LINKED ACCOUNT's balance, same as the ACCOUNT
        // branch above.
        $stmt = $pdo->prepare("
            SELECT
                c.card_id, c.card_number, c.card_last4, c.status AS card_status,
                c.is_frozen AS card_is_frozen,
                a.account_id, a.account_number, a.balance, a.held_balance,
                a.is_frozen AS account_is_frozen
            FROM cards c
            JOIN accounts a ON a.account_id = c.account_id
            WHERE c.card_number = :identifier
            LIMIT 1
        ");
        $stmt->execute([':identifier' => $identifier]);
        $card = $stmt->fetch(PDO::FETCH_ASSOC);

        if (!$card) {
            error_log("HOLD: Card not found: " . substr($identifier, -4));
            echo json_encode(["status" => "ERROR", "hold_placed" => false, "message" => "Card not found"]);
            exit;
        }

        if ($card['card_status'] !== 'ACTIVE') {
            echo json_encode(["status" => "ERROR", "hold_placed" => false, "message" => "Card is not active (status: {$card['card_status']})"]);
            exit;
        }

        if (!empty($card['card_is_frozen']) || !empty($card['account_is_frozen'])) {
            echo json_encode(["status" => "ERROR", "hold_placed" => false, "message" => "Card or linked account is frozen"]);
            exit;
        }

        $accountId = $card['account_id'];
        $balance = (float)$card['balance'];
        $heldBalance = (float)($card['held_balance'] ?? 0);
        $availableBalance = $balance - $heldBalance;

        error_log("Card found: card_id={$card['card_id']}, linked account_id={$accountId}, Available={$availableBalance}");

        if ($availableBalance < $amount) {
            echo json_encode([
                "status" => "ERROR",
                "hold_placed" => false,
                "message" => "Insufficient balance. Available: {$availableBalance}, Required: {$amount}"
            ]);
            exit;
        }

        $pdo->beginTransaction();
        try {
            // Same held_balance update as a plain ACCOUNT hold — the
            // card is just how this hold was authorized, not a
            // separate balance to track.
            $stmt = $pdo->prepare("
                UPDATE accounts
                SET held_balance = COALESCE(held_balance, 0) + :amount
                WHERE account_id = :account_id
                  AND balance - COALESCE(held_balance, 0) >= :needed
            ");
            $stmt->execute([':amount' => $amount, ':needed' => $amount, ':account_id' => $accountId]);
            // The check and the reservation are one statement, so two holds placed at the
            // same moment cannot both pass on the balance read above.
            if ($stmt->rowCount() === 0) {
                $pdo->rollBack();
                echo json_encode([
                    "status" => "ERROR",
                    "hold_placed" => false,
                    "message" => "Insufficient balance. Required: {$amount}"
                ]);
                exit;
            }

            error_log("Account held_balance updated via CARD: account_id={$accountId}, amount={$amount}");

            // asset_type = 'CARD' so downstream (release/debit, and
            // callers reading the response) know this hold originated
            // from a card, while account_id still points at the real
            // balance-holding row — exactly what the RELEASE/DEBIT
            // fixes above now correctly handle.
            $stmt = $pdo->prepare("
                INSERT INTO financial_holds
                (account_id, wallet_id, amount, hold_reference, session_id, status, expires_at, created_at, asset_type, requester, foreign_bank)
                VALUES
                (:account_id, NULL, :amount, :hold_reference, :session_id, 'ACTIVE', :expires_at, NOW(), 'CARD', :requester, :foreign_bank)
            ");
            $stmt->execute([
                ':account_id' => $accountId,
                ':amount' => $amount,
                ':hold_reference' => $holdReference,
                ':session_id' => $holdReference,
                ':expires_at' => $expiry,
                ':requester' => $requester,
                ':foreign_bank' => $destinationInstitution
            ]);

            $holdId = $pdo->lastInsertId();
            $pdo->commit();

            error_log("CARD hold placed successfully: hold_id={$holdId}, card_id={$card['card_id']}, account_id={$accountId}, reference={$holdReference}");

        } catch (PDOException $e) {
            $pdo->rollBack();
            error_log("HOLD: PLACE transaction rolled back for card, account_id={$accountId}, reference={$holdReference}: " . $e->getMessage());
            echo json_encode(["status" => "ERROR", "hold_placed" => false, "message" => "Database error: " . $e->getMessage()]);
            exit;
        }

        $responsePayload = [
            "status" => "SUCCESS",
            "hold_placed" => true,
            "hold_reference" => $holdReference,
            "session_id" => $holdReference,
            "hold_id" => $holdId,
            "asset_type" => "CARD",
            "account_id" => $accountId,
            "card_id" => $card['card_id'],
            "amount" => $amount,
            "available_balance" => $availableBalance - $amount,
            "message" => "Hold placed successfully on CARD",
            "requester" => $requester
        ];
        send_signed_response($responsePayload);

    } else {
        echo json_encode([
            "status" => "ERROR",
            "hold_placed" => false,
            "message" => "Unsupported asset_type: {$assetType}. Supported: ACCOUNT, WALLET, CARD"
        ]);
        exit;
    }

} catch (PDOException $e) {
    if (isset($pdo) && $pdo->inTransaction()) $pdo->rollBack();
    error_log("Hold.php PDO ERROR: " . $e->getMessage());
    error_log("Hold.php TRACE: " . $e->getTraceAsString());
    echo json_encode(["status" => "ERROR", "hold_placed" => false, "message" => "Database error: " . $e->getMessage()]);
} catch (Exception $e) {
    if (isset($pdo) && $pdo->inTransaction()) $pdo->rollBack();
    error_log("Hold.php ERROR: " . $e->getMessage());
    error_log("Hold.php TRACE: " . $e->getTraceAsString());
    echo json_encode(["status" => "ERROR", "hold_placed" => false, "message" => $e->getMessage()]);
}
?>
