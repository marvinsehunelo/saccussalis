<?php
// backend/api/v1/notify_debit.php

require_once __DIR__ . '/../../db.php';
require_once __DIR__ . '/../../helpers/crypto.php';
require_once __DIR__ . '/../../helpers/CertificateManager.php';
require_once __DIR__ . '/../../helpers/signed_request.php';

header('Content-Type: application/json');

try {
    $input = json_decode(file_get_contents('php://input'), true);
    
    // Only the shape of the body is logged: it carries a certificate and a signature, and can
    // carry a PIN.
    error_log("=== SACCUSSALIS NOTIFY_DEBIT.PHP RECEIVED === " . request_shape_for_log($input));

    // ============================================================
    // CERTIFICATE-BASED VERIFICATION (REQUIRED)
    // ============================================================
    
    if (!isset($input['certificate'])) {
        error_log("SACCUSSALIS NOTIFY_DEBIT: No certificate provided");
        echo json_encode([
            'status' => 'ERROR',
            'debited' => false,
            'message' => 'Certificate required - please upgrade to certificate-based authentication'
        ]);
        exit;
    }
    
    $certManager = new CertificateManager('SACCUSSALIS');
    $verification = $certManager->verifySignedRequest($input);
    $isValid = $verification['verified'];
    $requester = $verification['requester'];
    
    error_log("SACCUSSALIS NOTIFY_DEBIT: Certificate verification: " . ($isValid ? "VALID ✓" : "INVALID ✗"));
    error_log("SACCUSSALIS NOTIFY_DEBIT: Requester: {$requester}");
    
    if (!$isValid) {
        error_log("SACCUSSALIS NOTIFY_DEBIT: Certificate verification failed");
        echo json_encode([
            'status' => 'ERROR',
            'debited' => false,
            'message' => 'Certificate verification failed: ' . ($verification['message'] ?? 'Unknown error')
        ]);
        exit;
    }
    
    // Who may call: the same check as hold.php (HOLD_ALLOWED_SIGNERS; off when not set).
    $signer = log_safe(implode(',', certificate_common_names($input['certificate'])), 128);
    if (!signer_is_allowed($input['certificate'])) {
        error_log("SACCUSSALIS NOTIFY_DEBIT: REFUSED - Caller not allowed (signer: {$signer})");
        http_response_code(403);
        echo json_encode([
            'status' => 'ERROR',
            'debited' => false,
            'message' => 'Caller not allowed'
        ]);
        exit;
    }

    error_log("SACCUSSALIS NOTIFY_DEBIT: Request verified from {$requester} using certificate (signer: {$signer})");

    // ============================================================
    // PROCESS DEBIT
    // ============================================================

    // Initialize default values
    $debited = false;
    $hold = null;

    // Get parameters
    $holdReference = $input['hold_reference'] ?? $input['reference'] ?? null;
    $amount = floatval($input['amount'] ?? 0);
    $transactionReference = $input['transaction_reference'] ?? uniqid('DEBIT-');
    $fromBank = $input['source_institution'] ?? $input['from_bank'] ?? 'SACCUSSALIS';

    if (!$holdReference || $amount <= 0) {
        throw new Exception("Missing required parameters: hold_reference and amount");
    }

    $pdo->beginTransaction();

    // Get hold record with proper locking - check status = 'ACTIVE'
    $stmt = $pdo->prepare("
        SELECT * FROM financial_holds 
        WHERE hold_reference = ? AND status = 'ACTIVE'
        FOR UPDATE
    ");
    $stmt->execute([$holdReference]);
    $hold = $stmt->fetch(PDO::FETCH_ASSOC);

    if (!$hold) {
        throw new Exception("Active hold not found for reference: $holdReference");
    }

    error_log("SACCUSSALIS NOTIFY_DEBIT: Found hold ID={$hold['id']}, Amount={$hold['amount']}, AssetType={$hold['asset_type']}");

    // Determine debit amount
    $debitAmount = $amount > 0 ? $amount : (float)$hold['amount'];

    // ============================================================
    // PARTIAL CAPTURE (2026-10-15). A debit for less than the hold used to
    // take the asked amount and then close the whole hold as DEBITED: the
    // unused part stayed in held_balance for good (release refused it with
    // "not active (status: DEBITED)", and expiry skips DEBITED holds), so
    // the customer could never spend it. Now the asked amount is captured
    // and the rest stays ACTIVE under the same reference, for a later debit,
    // a release or expiry. A debit larger than the hold is refused.
    // ============================================================
    $heldNow = round((float)$hold['amount'], 2);
    $debitAmount = round($debitAmount, 2);
    if ($debitAmount - $heldNow > 0.01) {
        throw new Exception("Debit {$debitAmount} is more than the {$heldNow} held on {$holdReference}");
    }
    $remaining = round($heldNow - $debitAmount, 2);
    if ($remaining <= 0.01) {
        $remaining = 0.0;
    }
    $assetId = null;
    $assetType = strtoupper($hold['asset_type'] ?? 'WALLET');

    // ============================================================
    // BRANCH: CHECK ASSET_TYPE FIRST - NOT wallet_id/account_id
    // ACCOUNT / CARD DEBIT PATH — a card carries no balance of its
    // own; settling a CARD hold debits the linked account exactly
    // like an ACCOUNT hold. Only the asset_type value differs so
    // downstream records (ledger, response) correctly note this
    // debit originated from a card.
    // ============================================================
    if (($assetType === 'ACCOUNT' || $assetType === 'CARD') && !empty($hold['account_id'])) {
        // ============================================================
        // ACCOUNT / CARD DEBIT PATH
        // ============================================================
        error_log("SACCUSSALIS NOTIFY_DEBIT: Processing {$assetType} debit for account_id={$hold['account_id']}");
        
        $stmt = $pdo->prepare("
            SELECT balance, held_balance 
            FROM accounts 
            WHERE account_id = ? 
            FOR UPDATE
        ");
        $stmt->execute([$hold['account_id']]);
        $acctRow = $stmt->fetch(PDO::FETCH_ASSOC);
        
        if (!$acctRow) {
            throw new Exception("Account not found: {$hold['account_id']}");
        }
        
        $hold = array_merge($hold, $acctRow);

        // Update account balance and held_balance
        $stmt = $pdo->prepare("
            UPDATE accounts 
            SET balance = balance - ?,
                held_balance = GREATEST(COALESCE(held_balance,0) - ?, 0)
            WHERE account_id = ?
        ");
        $stmt->execute([$debitAmount, $debitAmount, $hold['account_id']]);

        // Get updated account balance
        $stmt = $pdo->prepare("
            SELECT balance, held_balance 
            FROM accounts 
            WHERE account_id = ?
        ");
        $stmt->execute([$hold['account_id']]);
        $updatedAsset = $stmt->fetch(PDO::FETCH_ASSOC);
        
        $assetId = $hold['account_id'];
        // Preserve the real originating asset_type (ACCOUNT or CARD)
        // instead of hardcoding 'ACCOUNT' — this value flows into the
        // ledger_entries.debit_account string and the response
        // payload below, both of which should honestly reflect that
        // this debit came from a card, not silently relabel it.
        // $assetType already holds the correct value from $hold['asset_type']
        // read earlier in this file — no reassignment needed here.

    } elseif ($assetType === 'WALLET' && !empty($hold['wallet_id'])) {
        // ============================================================
        // WALLET DEBIT PATH
        // ============================================================
        error_log("SACCUSSALIS NOTIFY_DEBIT: Processing WALLET debit for wallet_id={$hold['wallet_id']}");
        
        $stmt = $pdo->prepare("
            SELECT phone, user_id, balance, held_balance 
            FROM wallets 
            WHERE wallet_id = ? 
            FOR UPDATE
        ");
        $stmt->execute([$hold['wallet_id']]);
        $walletRow = $stmt->fetch(PDO::FETCH_ASSOC);
        
        if (!$walletRow) {
            throw new Exception("Wallet not found: {$hold['wallet_id']}");
        }
        
        $hold = array_merge($hold, $walletRow);

        // Update wallet balance and held_balance
        $stmt = $pdo->prepare("
            UPDATE wallets 
            SET balance = balance - ?,
                held_balance = GREATEST(COALESCE(held_balance,0) - ?, 0)
            WHERE wallet_id = ?
        ");
        $stmt->execute([$debitAmount, $debitAmount, $hold['wallet_id']]);

        // Get updated wallet balance
        $stmt = $pdo->prepare("
            SELECT balance, held_balance 
            FROM wallets 
            WHERE wallet_id = ?
        ");
        $stmt->execute([$hold['wallet_id']]);
        $updatedAsset = $stmt->fetch(PDO::FETCH_ASSOC);
        
        $assetId = $hold['wallet_id'];
        $assetType = 'WALLET';

    } else {
        throw new Exception("Hold {$holdReference} has invalid asset_type or missing ID. asset_type: {$assetType}, account_id: {$hold['account_id']}, wallet_id: {$hold['wallet_id']}");
    }

    // ============================================================
    // UPDATE HOLD STATUS TO DEBITED
    // ============================================================
    if ($remaining > 0) {
        if (!$pdo->query("SELECT 1 FROM information_schema.columns WHERE table_name = 'financial_holds' AND column_name = 'captured_amount'")->fetchColumn()) {
            $pdo->exec("ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS captured_amount NUMERIC(20,4) NOT NULL DEFAULT 0");
        }
        // Part captured: the hold stays ACTIVE for what is left.
        $stmt = $pdo->prepare("
            UPDATE financial_holds
            SET amount = :remaining, captured_amount = COALESCE(captured_amount, 0) + :captured,
                debited_by = :requester, signature_verified = :sig_verified
            WHERE id = :id
        ");
        $stmt->execute([
            ':remaining' => $remaining,
            ':captured' => $debitAmount,
            ':id' => $hold['id'],
            ':requester' => $requester,
            ':sig_verified' => $isValid ? 1 : 0
        ]);
    } else {
        $stmt = $pdo->prepare("
            UPDATE financial_holds 
            SET status = 'DEBITED', 
                cashout_confirmed = TRUE,
                debited_by = :requester,
                signature_verified = :sig_verified
            WHERE id = :id
        ");
        $stmt->execute([
            ':id' => $hold['id'],
            ':requester' => $requester,
            ':sig_verified' => $isValid ? 1 : 0
        ]);
    }

    // ============================================================
    // CREDIT THE SETTLEMENT ACCOUNT
    // ============================================================
    $settlementAccount = '111111111';
    $stmt = $pdo->prepare("
        UPDATE accounts 
        SET balance = balance + ? 
        WHERE account_number = ?
        RETURNING balance
    ");
    $stmt->execute([$debitAmount, $settlementAccount]);
    $settlement = $stmt->fetch(PDO::FETCH_ASSOC);

    if (!$settlement) {
        throw new Exception("Settlement account not found");
    }

    error_log("SACCUSSALIS NOTIFY_DEBIT: Settlement account {$settlementAccount} new balance: {$settlement['balance']}");

    // ============================================================
    // CREATE SETTLEMENT RECORD - ONLY COLUMNS THAT EXIST
    // ============================================================
    $stmt = $pdo->prepare("
        INSERT INTO settlements 
            (settlement_ref, type, amount, issuer_bank, status, created_at)
        VALUES 
            (?, 'HOLD_SETTLEMENT', ?, ?, 'completed', NOW())
        RETURNING settlement_id
    ");
    
    $stmt->execute([
        $transactionReference,
        $debitAmount,
        $fromBank
    ]);
    $settlementId = $stmt->fetchColumn();
    error_log("SACCUSSALIS NOTIFY_DEBIT: Settlement record created ID={$settlementId}");

    // ============================================================
    // CREATE LEDGER ENTRY - ONLY COLUMNS THAT EXIST
    // ============================================================
    $debitAccount = $assetType . ':' . $assetId;
    $creditAccount = 'ACCOUNT:' . $settlementAccount;
    
    $stmt = $pdo->prepare("
        INSERT INTO ledger_entries 
            (reference, debit_account, credit_account, amount, currency, notes, created_at)
        VALUES 
            (?, ?, ?, ?, 'BWP', 'Hold settlement', NOW())
    ");
    $stmt->execute([
        $transactionReference,
        $debitAccount,
        $creditAccount,
        $debitAmount
    ]);

    $pdo->commit();
    $debited = true;

    error_log("SACCUSSALIS NOTIFY_DEBIT: Debit completed successfully - Ref: {$transactionReference}, AssetType: {$assetType}");

    // ============================================================
    // SEND SIGNED RESPONSE WITH CERTIFICATE
    // ============================================================
    $availableBalance = (float)($updatedAsset['balance'] ?? 0) - (float)($updatedAsset['held_balance'] ?? 0);
    
    $responsePayload = [
        'status' => 'SUCCESS',
        'debited' => true,
        'transaction_reference' => $transactionReference,
        'hold_reference' => $holdReference,
        'amount' => $debitAmount,
        'partial' => $remaining > 0,
        'remaining_held' => $remaining,
        'hold_status' => $remaining > 0 ? 'ACTIVE' : 'DEBITED',
        'asset_type' => $assetType,
        'asset_id' => $assetId,
        'new_balance' => (float)($updatedAsset['balance'] ?? 0),
        'held_balance' => (float)($updatedAsset['held_balance'] ?? 0),
        'available_balance' => $availableBalance,
        'message' => "Funds debited from {$assetType} and settled successfully",
        'requester' => $requester,
        'signature_verified' => $isValid
    ];
    
    send_signed_response($responsePayload);

} catch (Exception $e) {
    if (isset($pdo) && $pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log("SACCUSSALIS notify_debit.php ERROR: " . $e->getMessage());
    error_log("SACCUSSALIS notify_debit.php Input: " . request_shape_for_log($input ?? null));
    
    http_response_code(400);
    echo json_encode([
        'status' => 'ERROR',
        'debited' => false,
        'message' => 'Bank communication failed',
        'reason' => $e->getMessage(),
        'timestamp' => time()
    ]);
}
?>
