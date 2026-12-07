<?php
// tests/sandbox_customer_test.php
//
// The sandbox-only "open a test customer" call (VouchMorph P249): backend/helpers/sandbox_customers.php
// and backend/api/v1/sandbox/customer.php. Command line only:
//     php tests/sandbox_customer_test.php                       the request checks, no database
//     SANDBOX_TEST_DB_URL=postgresql://u:p@host/db php tests/sandbox_customer_test.php
//                                                               also against a throwaway Postgres database,
//                                                               in its own schema, dropped at the end
// Every customer below is made up.

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

require_once __DIR__ . '/../backend/helpers/sandbox_customers.php';

$failed = 0;
function check(string $name, bool $ok): void
{
    global $failed;
    $failed += $ok ? 0 : 1;
    printf("%s  %s\n", $ok ? 'PASS' : 'FAIL', $name);
}

$good = ['reference' => 'Acme-Bank.Sender@example.com', 'name' => 'Acme  Bank Sender Test', 'phone' => '+267 74 100 001', 'opening_balance' => '5000'];
$r = sandbox_customer_request($good);
check('a good request is taken', $r['ok'] === true);
check('the reference is kept in lower case', ($r['reference'] ?? '') === 'acme-bank.sender@example.com');
check('spaces in the phone are dropped', ($r['phone'] ?? '') === '+26774100001');
check('the balance is written with 2 decimals', ($r['balance'] ?? '') === '5000.00');
check('no balance means 0.00', sandbox_customer_request(['opening_balance' => ''] + $good)['balance'] === '0.00');
foreach ([
    'a reference that is no e-mail' => ['reference' => 'acme'],
    'a name with <' => ['name' => '<b>x</b>'],
    'a one-letter name' => ['name' => 'A'],
    'a phone with letters' => ['phone' => '+267abc'],
    'a negative balance' => ['opening_balance' => '-5'],
    'more than P100,000' => ['opening_balance' => '100000.01'],
    'three decimals' => ['opening_balance' => '1.005'],
] as $what => $bad) {
    check($what . ' is refused', sandbox_customer_request($bad + $good)['ok'] === false);
}

$url = getenv('SANDBOX_TEST_DB_URL');
if (!$url) {
    echo "(set SANDBOX_TEST_DB_URL to a throwaway Postgres database to check the database part)\n";
    exit($failed === 0 ? 0 : 1);
}

$p = parse_url($url);
$pdo = new PDO(sprintf('pgsql:host=%s;port=%s;dbname=%s', $p['host'] ?? 'localhost', $p['port'] ?? 5432, ltrim($p['path'] ?? '', '/')),
    urldecode($p['user'] ?? ''), urldecode($p['pass'] ?? ''), [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
$schema = 'sandbox_customer_test';
$pdo->exec("DROP SCHEMA IF EXISTS {$schema} CASCADE; CREATE SCHEMA {$schema}; SET search_path TO {$schema}");
// The columns of database/SaccusSalisbank.sql that the call touches.
$pdo->exec("CREATE TABLE users (user_id SERIAL PRIMARY KEY, full_name VARCHAR(128) NOT NULL, email VARCHAR(128) NOT NULL UNIQUE,
    phone VARCHAR(32) NOT NULL UNIQUE, password_hash VARCHAR(255) NOT NULL, role VARCHAR(32) NOT NULL DEFAULT 'customer',
    kyc_status VARCHAR(32) DEFAULT 'pending', status VARCHAR(32) NOT NULL DEFAULT 'active', created_at TIMESTAMP NOT NULL DEFAULT NOW(), updated_at TIMESTAMP NOT NULL DEFAULT NOW())");
$pdo->exec("CREATE TABLE accounts (account_id SERIAL PRIMARY KEY, user_id INT NOT NULL REFERENCES users (user_id), account_number VARCHAR(64) NOT NULL UNIQUE,
    account_type VARCHAR(32) NOT NULL DEFAULT 'savings', currency CHAR(3) NOT NULL DEFAULT 'BWP', balance NUMERIC(20,4) NOT NULL DEFAULT 0,
    held_balance NUMERIC(20,4) DEFAULT 0, is_frozen BOOLEAN NOT NULL DEFAULT FALSE, created_at TIMESTAMP NOT NULL DEFAULT NOW(), updated_at TIMESTAMP NOT NULL DEFAULT NOW())");
$pdo->exec("CREATE TABLE transactions (transaction_id BIGSERIAL PRIMARY KEY, user_id INT NOT NULL, reference VARCHAR(128), from_account VARCHAR(128),
    to_account VARCHAR(128), amount NUMERIC(20,4) NOT NULL, type VARCHAR(32) NOT NULL, direction VARCHAR(8), channel VARCHAR(64),
    status VARCHAR(32) NOT NULL DEFAULT 'pending', notes TEXT, created_at TIMESTAMP NOT NULL DEFAULT NOW(), updated_at TIMESTAMP NOT NULL DEFAULT NOW())");

try {
    $first = sandbox_open_customer($pdo, sandbox_customer_request($good));
    check('a new customer is opened: 201', $first['status'] === 201 && $first['body']['created'] === true);
    check('with a savings account number', preg_match('/^SAV[0-9]{8}$/', $first['body']['identifier']) === 1);
    check('the balance is the opening balance', $first['body']['balance'] === '5000.00');
    $row = $pdo->query("SELECT u.kyc_status, u.role, a.account_type, a.balance FROM users u JOIN accounts a ON a.user_id = u.user_id")->fetch();
    check('the customer is a KYC-approved customer', $row['kyc_status'] === 'approved' && $row['role'] === 'customer');
    check('a savings account with P5,000.00 in it', $row['account_type'] === 'savings' && (float)$row['balance'] === 5000.0);
    check('the opening balance is written as a deposit', (int)$pdo->query("SELECT COUNT(*) FROM transactions WHERE type = 'deposit' AND amount = 5000 AND status = 'completed'")->fetchColumn() === 1);

    $again = sandbox_open_customer($pdo, sandbox_customer_request($good));
    check('asking again gives the same account: 200, nothing new', $again['status'] === 200 && $again['body']['created'] === false
        && $again['body']['identifier'] === $first['body']['identifier']);
    check('one customer, one account, one deposit', (int)$pdo->query('SELECT COUNT(*) FROM users')->fetchColumn() === 1
        && (int)$pdo->query('SELECT COUNT(*) FROM accounts')->fetchColumn() === 1 && (int)$pdo->query('SELECT COUNT(*) FROM transactions')->fetchColumn() === 1);

    $taken = sandbox_open_customer($pdo, sandbox_customer_request(['reference' => 'someone.else@example.com'] + $good));
    check('another customer\'s phone is refused: 409', $taken['status'] === 409 && $taken['body']['error'] === 'phone_taken');

    $empty = sandbox_open_customer($pdo, sandbox_customer_request(['reference' => 'acme-bank.receiver@example.com', 'phone' => '+26774100002', 'opening_balance' => '0'] + $good));
    check('a receiver starts at 0.00, with no deposit written', $empty['status'] === 201 && $empty['body']['balance'] === '0.00'
        && (int)$pdo->query('SELECT COUNT(*) FROM transactions')->fetchColumn() === 1);
    check('nobody can sign in as one: a random password', password_verify('', (string)$pdo->query('SELECT password_hash FROM users LIMIT 1')->fetchColumn()) === false);
} finally {
    $pdo->exec("DROP SCHEMA IF EXISTS {$schema} CASCADE");
}

exit($failed === 0 ? 0 : 1);
