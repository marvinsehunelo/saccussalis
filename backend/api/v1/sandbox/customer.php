<?php
// POST /backend/api/v1/sandbox/customer.php
//
// SANDBOX ONLY (VouchMorph P249): opens a made-up customer and their savings account for a VouchMorph
// partner sandbox dummy account (backend/helpers/sandbox_customers.php).
//
// It exists only where SANDBOX_TEST_ACCOUNTS_KEY is set (32 characters or more): this bank's sandbox
// copy. Anywhere else it answers 404, as if it were not here. The caller sends the same value as
// X-Sandbox-Key; VouchMorph's sandbox keeps it as SACCUSSALIS_TEST_ACCOUNTS_KEY.
//
//   {"reference": "<dummy account e-mail>", "name": "...", "phone": "+267...", "opening_balance": "5000.00"}
//   201 opened, 200 already there (the same account), 400 bad request, 401 wrong key, 409 phone taken

require_once __DIR__ . '/../../../helpers/sandbox_customers.php';

header('Content-Type: application/json');
header('Cache-Control: no-store');

$key = getenv('SANDBOX_TEST_ACCOUNTS_KEY');
if (!is_string($key) || strlen($key) < 32) {
    http_response_code(404);
    echo json_encode(['success' => false, 'message' => 'Not found']);
    exit;
}
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    http_response_code(405);
    header('Allow: POST');
    echo json_encode(['success' => false, 'message' => 'POST only']);
    exit;
}
$given = $_SERVER['HTTP_X_SANDBOX_KEY'] ?? '';
if (!is_string($given) || !hash_equals($key, $given)) {
    http_response_code(401);
    echo json_encode(['success' => false, 'error' => 'unauthorized', 'message' => 'Send the sandbox key as X-Sandbox-Key.']);
    exit;
}

$input = json_decode((string)file_get_contents('php://input'), true);
$request = sandbox_customer_request(is_array($input) ? $input : []);
if (!$request['ok']) {
    http_response_code(400);
    echo json_encode(['success' => false, 'error' => 'bad_request', 'message' => $request['message']]);
    exit;
}

require_once __DIR__ . '/../../../db.php';
if (!isset($pdo) || !($pdo instanceof PDO)) {
    http_response_code(503);
    echo json_encode(['success' => false, 'message' => 'The database cannot be reached. Try again.']);
    exit;
}

$answer = sandbox_open_customer($pdo, $request);
http_response_code($answer['status']);
echo json_encode($answer['body']);
