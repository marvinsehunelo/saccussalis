-- Holds on accounts, and the settlement account notify_debit.php credits.
--
-- backend/api/v1/hold.php places holds on accounts and cards as well as wallets, and the
-- release, debit, cash-out and settlement code records who did what on the hold. The
-- financial_holds table in SaccusSalisbank.sql was made for wallets only, so a hold on an
-- account failed (wallet_id NOT NULL, no account_id column) and the later steps wrote to
-- columns that did not exist. This adds every column the code writes, and lets wallet_id be
-- empty for a hold that is not on a wallet.
--
-- notify_debit.php credits the settlement account 111111111 when a hold is debited. The
-- schema never opened it, so the debit failed after the hold was marked DEBITED. It is opened
-- here for the first admin user, in BWP, with nothing in it.
--
-- Apply by hand:
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/migrations/2026_12_07_hold_columns_and_settlement_account.sql
--
-- Idempotent, safe to re-run.

BEGIN;

ALTER TABLE financial_holds ALTER COLUMN wallet_id DROP NOT NULL;
ALTER TABLE financial_holds ALTER COLUMN session_id DROP NOT NULL;
-- A hold for a payment to someone's ID or phone has no other bank yet: the person chooses
-- where it goes only when they claim it. hold.php records foreign_bank as empty then.
ALTER TABLE financial_holds ALTER COLUMN foreign_bank DROP NOT NULL;

-- what the hold is on, and who asked for it (hold.php)
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS account_id      BIGINT;
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS asset_type      VARCHAR(20);
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS requester       VARCHAR(50);
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS updated_at      TIMESTAMP;

-- debited (notify_debit.php, atm/ATMService.php)
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS debited_at          TIMESTAMP;
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS debited_by          VARCHAR(50);
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS signature_verified  BOOLEAN;

-- released (lib/hold_release.php)
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS release_reason  TEXT;
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS released_by     VARCHAR(50);

-- cash-out confirmed (confirm_cashout.php)
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS confirmed_by                     VARCHAR(50);
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS confirmation_signature_verified  BOOLEAN;

-- settled (settlement/cashout_settlements.php)
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS settlement_ref       VARCHAR(50);
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS settled_by           VARCHAR(50);
ALTER TABLE financial_holds ADD COLUMN IF NOT EXISTS settlement_verified  BOOLEAN;

-- the settlement account notify_debit.php credits
INSERT INTO accounts (user_id, account_number, account_type, currency, balance)
SELECT u.user_id, '111111111', 'settlement', 'BWP', 0
FROM users u
WHERE u.role = 'admin'
ORDER BY u.user_id
LIMIT 1
ON CONFLICT (account_number) DO NOTHING;

COMMIT;
