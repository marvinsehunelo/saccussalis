<?php
// backend/helpers/sandbox_customers.php
//
// SANDBOX ONLY (VouchMorph P249). Opens a made-up customer and their savings account, for a
// VouchMorph partner sandbox dummy account, so the partner desk does not have to make them by hand.
// Used by backend/api/v1/sandbox/customer.php, which exists only where SANDBOX_TEST_ACCOUNTS_KEY is
// set: this bank's sandbox copy. Production never sets it, so there the address answers 404.
//
// One customer per reference (the dummy account's e-mail at VouchMorph): asking again gives the same
// customer and account back and opens nothing new. A phone number already used by another customer
// is refused. The opening balance is test money (at most P100,000), written as a deposit.

// Included only: opened as a page of its own, it is not here.
if (PHP_SAPI !== 'cli' && realpath((string)($_SERVER['SCRIPT_FILENAME'] ?? '')) === __FILE__) {
    http_response_code(404);
    exit;
}

/** The settings of a request, checked; or the reason it is refused. */
function sandbox_customer_request(array $in): array
{
    $text = static fn (string $k): string => is_scalar($in[$k] ?? null) ? trim((string)$in[$k]) : '';
    $reference = strtolower($text('reference'));
    $name = preg_replace('/\s+/u', ' ', $text('name'));
    $phone = preg_replace('/[\s-]/', '', $text('phone'));
    $balance = $text('opening_balance') === '' ? '0.00' : $text('opening_balance');

    if (strlen($reference) > 128 || filter_var($reference, FILTER_VALIDATE_EMAIL) === false) {
        return ['ok' => false, 'message' => 'reference is the dummy account\'s e-mail address'];
    }
    if (mb_strlen($name) < 2 || mb_strlen($name) > 128 || preg_match('/[<>\x00-\x1F]/', $name) === 1) {
        return ['ok' => false, 'message' => 'name is 2 to 128 characters, with no < or >'];
    }
    if (preg_match('/^\+?[0-9]{7,15}$/', $phone) !== 1) {
        return ['ok' => false, 'message' => 'phone is 7 to 15 digits, with an optional +'];
    }
    if (preg_match('/^[0-9]{1,6}(\.[0-9]{1,2})?$/', $balance) !== 1 || (float)$balance > 100000) {
        return ['ok' => false, 'message' => 'opening_balance is test money from 0 to 100000.00'];
    }
    return ['ok' => true, 'reference' => $reference, 'name' => $name, 'phone' => $phone, 'balance' => number_format((float)$balance, 2, '.', '')];
}

/**
 * Opens (or finds) the customer and their savings account.
 *
 * @return array{status: int, body: array}
 */
function sandbox_open_customer(PDO $pdo, array $request): array
{
    // A copy of the database loaded from a dump can have its id sequences behind its rows: an insert
    // then meets an id already taken. Each try moves the sequence on, so a few tries get past it.
    for ($try = 1; ; $try++) {
        $answer = sandbox_open_customer_once($pdo, $request);
        if (empty($answer['again']) || $try >= 5) {
            unset($answer['again']);
            return $answer;
        }
    }
}

/** @return array{status: int, body: array, again?: bool} */
function sandbox_open_customer_once(PDO $pdo, array $request): array
{
    $pdo->beginTransaction();
    try {
        $find = $pdo->prepare('SELECT user_id, full_name FROM users WHERE lower(email) = :email FOR UPDATE');
        $find->execute(['email' => $request['reference']]);
        $user = $find->fetch(PDO::FETCH_ASSOC);
        $created = false;

        if ($user === false) {
            $taken = $pdo->prepare('SELECT 1 FROM users WHERE phone = :phone');
            $taken->execute(['phone' => $request['phone']]);
            if ($taken->fetchColumn() !== false) {
                $pdo->rollBack();
                return ['status' => 409, 'body' => ['success' => false, 'error' => 'phone_taken', 'message' => 'Another customer has this phone number.']];
            }
            // Nobody signs in as a test customer: the password is random and never kept anywhere.
            $add = $pdo->prepare("INSERT INTO users (full_name, email, phone, password_hash, role, created_at)
                                  VALUES (:name, :email, :phone, :hash, 'customer', NOW()) RETURNING user_id");
            $add->execute(['name' => $request['name'], 'email' => $request['reference'], 'phone' => $request['phone'],
                'hash' => password_hash(bin2hex(random_bytes(24)), PASSWORD_BCRYPT)]);
            $user = ['user_id' => (int)$add->fetchColumn(), 'full_name' => $request['name']];
            if (sandbox_has_column($pdo, 'users', 'kyc_status')) {
                $pdo->prepare("UPDATE users SET kyc_status = 'approved' WHERE user_id = :id")->execute(['id' => $user['user_id']]);
            }
            $created = true;
        }

        $acc = $pdo->prepare("SELECT account_number, currency, balance FROM accounts WHERE user_id = :id
                              ORDER BY (account_type = 'savings') DESC, account_id LIMIT 1");
        $acc->execute(['id' => $user['user_id']]);
        $account = $acc->fetch(PDO::FETCH_ASSOC);

        if ($account === false) {
            $number = 'SAV' . str_pad((string)$user['user_id'], 8, '0', STR_PAD_LEFT);
            $used = $pdo->prepare('SELECT 1 FROM accounts WHERE account_number = :n');
            $used->execute(['n' => $number]);
            if ($used->fetchColumn() !== false) {
                $number = 'SBX' . strtoupper(bin2hex(random_bytes(5)));
            }
            $pdo->prepare("INSERT INTO accounts (user_id, account_number, account_type, currency, balance) VALUES (:id, :n, 'savings', 'BWP', :b)")
                ->execute(['id' => $user['user_id'], 'n' => $number, 'b' => $request['balance']]);
            if ((float)$request['balance'] > 0) {
                $pdo->prepare("INSERT INTO transactions (user_id, reference, to_account, amount, type, direction, channel, status, notes)
                               VALUES (:id, :ref, :n, :b, 'deposit', 'credit', 'sandbox', 'completed', 'opening balance: test money for a VouchMorph sandbox dummy account')")
                    ->execute(['id' => $user['user_id'], 'ref' => 'SBX-OPEN-' . $number, 'n' => $number, 'b' => $request['balance']]);
            }
            $account = ['account_number' => $number, 'currency' => 'BWP', 'balance' => $request['balance']];
            $created = true;
        }
        $pdo->commit();
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        if ($e instanceof PDOException && $e->getCode() === '23505' && str_contains($e->getMessage(), '_pkey')) {
            return ['status' => 500, 'body' => [], 'again' => true];
        }
        error_log('[sandbox customer] ' . get_class($e) . ': ' . $e->getMessage());
        return ['status' => 500, 'body' => ['success' => false, 'error' => 'internal_error', 'message' => 'The customer could not be opened. Nothing was kept.']];
    }

    return ['status' => $created ? 201 : 200, 'body' => [
        'success' => true,
        'created' => $created,
        'institution' => 'SACCUSSALIS',
        'asset_type' => 'ACCOUNT',
        'identifier' => (string)$account['account_number'],
        'identifier_type' => 'account_number',
        'account_name' => (string)$user['full_name'],
        'currency' => (string)$account['currency'],
        'balance' => number_format((float)$account['balance'], 2, '.', ''),
    ]];
}

function sandbox_has_column(PDO $pdo, string $table, string $column): bool
{
    $q = $pdo->prepare('SELECT 1 FROM information_schema.columns WHERE table_schema = current_schema() AND table_name = :t AND column_name = :c');
    $q->execute(['t' => $table, 'c' => $column]);
    return $q->fetchColumn() !== false;
}
