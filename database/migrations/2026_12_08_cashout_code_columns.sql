-- The columns backend/api/v1/atm/generate_code.php writes when VouchMorph asks for a cash-out
-- code (an identity claim or a swap paid out as cash at an ATM).
--
-- The live schema (backup.sql) has none of them, so every cash-out code failed with
-- "Token generation failed" before anything was issued; VouchMorph then kept the money held,
-- as it should, but the person could never collect it as cash. Found by the end-to-end run of
-- an identity claim paid out as cash (8 December 2026).
--
-- Apply by hand:
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/migrations/2026_12_08_cashout_code_columns.sql
--
-- Idempotent, safe to re-run. Adds columns only; changes no data.

BEGIN;

-- the voucher held for the code
ALTER TABLE cash_instruments ADD COLUMN IF NOT EXISTS requester            VARCHAR(50);
ALTER TABLE cash_instruments ADD COLUMN IF NOT EXISTS signature_verified   BOOLEAN;
ALTER TABLE cash_instruments ADD COLUMN IF NOT EXISTS verification_method  VARCHAR(30);

-- the code itself: only its hash is needed to check it at the ATM
ALTER TABLE sat_tokens ADD COLUMN IF NOT EXISTS code_hash            VARCHAR(128);
ALTER TABLE sat_tokens ADD COLUMN IF NOT EXISTS requester            VARCHAR(50);
ALTER TABLE sat_tokens ADD COLUMN IF NOT EXISTS signature_verified   BOOLEAN;
ALTER TABLE sat_tokens ADD COLUMN IF NOT EXISTS verification_method  VARCHAR(30);
ALTER TABLE sat_tokens ADD COLUMN IF NOT EXISTS updated_at           TIMESTAMP;

-- the bank's own log line for the code
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS requester            VARCHAR(50);
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS signature_verified   BOOLEAN;
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS verification_method  VARCHAR(30);

COMMIT;
