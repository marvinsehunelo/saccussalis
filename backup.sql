--
-- Schema only (P251, 8 December 2026). The data of this dump was removed: it held people's
-- phone numbers, e-mail addresses and password hashes, which do not belong in Git.
-- Its tables, columns, types and constraints are unchanged, so the code's notes that read
-- "the live schema (backup.sql)" still hold. Earlier commits still have the data: rewrite
-- the history (git filter-repo) or treat it as exposed.
--
--
-- PostgreSQL database dump
--

\restrict OuEmUhSQUIVAvcoJ4H8DCGOxwyEZF11UHQTP6yOMPcRIquML91awjoSwxRY47cb

-- Dumped from database version 16.11 (Ubuntu 16.11-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.11 (Ubuntu 16.11-0ubuntu0.24.04.1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: prevent_hard_delete(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.prevent_hard_delete() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'Hard deletes are forbidden on financial records';
END;
$$;


ALTER FUNCTION public.prevent_hard_delete() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: account_freezes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.account_freezes (
    freeze_id integer NOT NULL,
    account_id integer NOT NULL,
    reason character varying(255),
    status character varying(32) DEFAULT 'active'::character varying,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    released_at timestamp without time zone
);


ALTER TABLE public.account_freezes OWNER TO postgres;

--
-- Name: account_freezes_freeze_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.account_freezes_freeze_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.account_freezes_freeze_id_seq OWNER TO postgres;

--
-- Name: account_freezes_freeze_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.account_freezes_freeze_id_seq OWNED BY public.account_freezes.freeze_id;


--
-- Name: accounting_closures; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.accounting_closures (
    closure_date date NOT NULL,
    closed_by integer,
    closed_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    closure_type character varying(20),
    remarks text,
    CONSTRAINT accounting_closures_closure_type_check CHECK (((closure_type)::text = ANY ((ARRAY['EOD'::character varying, 'EOM'::character varying, 'EOY'::character varying])::text[])))
);


ALTER TABLE public.accounting_closures OWNER TO postgres;

--
-- Name: accounts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.accounts (
    account_id integer NOT NULL,
    user_id integer NOT NULL,
    account_number character varying(64) NOT NULL,
    account_type character varying(32) DEFAULT 'savings'::character varying NOT NULL,
    currency character(3) DEFAULT 'BWP'::bpchar NOT NULL,
    balance numeric(20,4) DEFAULT 0.0000 NOT NULL,
    is_frozen boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    held_balance numeric(20,4) DEFAULT 0.0000
);


ALTER TABLE public.accounts OWNER TO postgres;

--
-- Name: accounts_account_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.accounts_account_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.accounts_account_id_seq OWNER TO postgres;

--
-- Name: accounts_account_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.accounts_account_id_seq OWNED BY public.accounts.account_id;


--
-- Name: api_keys; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.api_keys (
    id bigint NOT NULL,
    client_name character varying(100) NOT NULL,
    api_key character varying(255) NOT NULL,
    active boolean DEFAULT true,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.api_keys OWNER TO postgres;

--
-- Name: api_keys_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.api_keys_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.api_keys_id_seq OWNER TO postgres;

--
-- Name: api_keys_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.api_keys_id_seq OWNED BY public.api_keys.id;


--
-- Name: atm_authorizations; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.atm_authorizations (
    auth_id bigint NOT NULL,
    sat_code character varying(40),
    trace_number character varying(50),
    acquirer_bank character varying(30),
    amount numeric(12,2),
    response_code character varying(5),
    auth_code character varying(20),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    dispense_trace character varying(60)
);


ALTER TABLE public.atm_authorizations OWNER TO postgres;

--
-- Name: atm_authorizations_auth_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.atm_authorizations_auth_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.atm_authorizations_auth_id_seq OWNER TO postgres;

--
-- Name: atm_authorizations_auth_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.atm_authorizations_auth_id_seq OWNED BY public.atm_authorizations.auth_id;


--
-- Name: atm_transactions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.atm_transactions (
    id integer NOT NULL,
    atm_id integer,
    user_id integer,
    transaction_reference character varying(100),
    amount numeric(15,2),
    status character varying(30),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.atm_transactions OWNER TO postgres;

--
-- Name: atm_transactions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.atm_transactions_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.atm_transactions_id_seq OWNER TO postgres;

--
-- Name: atm_transactions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.atm_transactions_id_seq OWNED BY public.atm_transactions.id;


--
-- Name: atms; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.atms (
    id integer NOT NULL,
    atm_code character varying(50) NOT NULL,
    location text,
    status character varying(20) DEFAULT 'ACTIVE'::character varying,
    cash_balance numeric(15,2) DEFAULT 0,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.atms OWNER TO postgres;

--
-- Name: atms_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.atms_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.atms_id_seq OWNER TO postgres;

--
-- Name: atms_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.atms_id_seq OWNED BY public.atms.id;


--
-- Name: audit_logs; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.audit_logs (
    id integer NOT NULL,
    entity character varying(64) NOT NULL,
    entity_id integer,
    category character varying(64) DEFAULT 'system'::character varying NOT NULL,
    action character varying(128) NOT NULL,
    performed_by integer,
    severity character varying(32) DEFAULT 'info'::character varying,
    ip_address character varying(45) DEFAULT NULL::character varying,
    user_agent text,
    old_value text,
    new_value text,
    performed_at timestamp without time zone DEFAULT now()
);


ALTER TABLE public.audit_logs OWNER TO postgres;

--
-- Name: audit_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.audit_logs_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.audit_logs_id_seq OWNER TO postgres;

--
-- Name: audit_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.audit_logs_id_seq OWNED BY public.audit_logs.id;


--
-- Name: bank_info; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.bank_info (
    id integer NOT NULL,
    bank_name character varying(128) DEFAULT NULL::character varying,
    bank_code character varying(64) DEFAULT NULL::character varying,
    branch_code character varying(64) DEFAULT NULL::character varying,
    central_account_number character varying(64) DEFAULT NULL::character varying,
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now()
);


ALTER TABLE public.bank_info OWNER TO postgres;

--
-- Name: bank_info_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.bank_info_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.bank_info_id_seq OWNER TO postgres;

--
-- Name: bank_info_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.bank_info_id_seq OWNED BY public.bank_info.id;


--
-- Name: cash_instruments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cash_instruments (
    instrument_id bigint NOT NULL,
    phone character varying(20) NOT NULL,
    instrument_type character varying(10) NOT NULL,
    wallet_id bigint,
    pin_id bigint,
    reserved_amount numeric(12,2) DEFAULT 0.00 NOT NULL,
    status character varying(20) DEFAULT 'ACTIVE'::character varying,
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now(),
    hold_reference character varying(50),
    cashed_out_at timestamp without time zone,
    foreign_atm_id character varying(50),
    failure_reason text
);


ALTER TABLE public.cash_instruments OWNER TO postgres;

--
-- Name: cash_instruments_instrument_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cash_instruments_instrument_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cash_instruments_instrument_id_seq OWNER TO postgres;

--
-- Name: cash_instruments_instrument_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cash_instruments_instrument_id_seq OWNED BY public.cash_instruments.instrument_id;


--
-- Name: central_bank_link; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.central_bank_link (
    id integer NOT NULL,
    central_bank_code character varying(64) DEFAULT NULL::character varying,
    central_account_number character varying(64) DEFAULT NULL::character varying,
    linked_at timestamp without time zone DEFAULT now(),
    metadata jsonb
);


ALTER TABLE public.central_bank_link OWNER TO postgres;

--
-- Name: central_bank_link_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.central_bank_link_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.central_bank_link_id_seq OWNER TO postgres;

--
-- Name: central_bank_link_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.central_bank_link_id_seq OWNED BY public.central_bank_link.id;


--
-- Name: chart_of_accounts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.chart_of_accounts (
    coa_code character varying(20) NOT NULL,
    coa_name character varying(255) NOT NULL,
    coa_type character varying(20),
    parent_coa_code character varying(20),
    is_customer_account boolean DEFAULT false,
    is_trust_account boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chart_of_accounts_coa_type_check CHECK (((coa_type)::text = ANY ((ARRAY['asset'::character varying, 'liability'::character varying, 'equity'::character varying, 'income'::character varying, 'expense'::character varying])::text[])))
);


ALTER TABLE public.chart_of_accounts OWNER TO postgres;

--
-- Name: clearing_positions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.clearing_positions (
    id bigint NOT NULL,
    debtor_bank character varying(30),
    creditor_bank character varying(30),
    amount numeric(12,2),
    reference character varying(50),
    status character varying(20) DEFAULT 'PENDING'::character varying,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.clearing_positions OWNER TO postgres;

--
-- Name: clearing_positions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.clearing_positions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.clearing_positions_id_seq OWNER TO postgres;

--
-- Name: clearing_positions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.clearing_positions_id_seq OWNED BY public.clearing_positions.id;


--
-- Name: ledger_accounts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ledger_accounts (
    id integer NOT NULL,
    account_name character varying(128) NOT NULL,
    account_number character varying(64) NOT NULL,
    account_type character varying(32) DEFAULT 'user'::character varying,
    currency character varying(8) DEFAULT 'BWP'::character varying,
    balance numeric(20,4) DEFAULT 0.0000,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    owner_type character varying(32),
    owner_id integer
);


ALTER TABLE public.ledger_accounts OWNER TO postgres;

--
-- Name: daily_trial_balance; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.daily_trial_balance AS
 SELECT currency,
    sum(balance) AS total_balance,
    count(*) AS account_count
   FROM public.ledger_accounts
  GROUP BY currency;


ALTER VIEW public.daily_trial_balance OWNER TO postgres;

--
-- Name: data_retention_policies; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.data_retention_policies (
    entity_name character varying(100) NOT NULL,
    retention_years integer NOT NULL,
    legal_basis text,
    last_reviewed date
);


ALTER TABLE public.data_retention_policies OWNER TO postgres;

--
-- Name: disaster_recovery_tests; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.disaster_recovery_tests (
    test_id bigint NOT NULL,
    test_date date NOT NULL,
    test_type character varying(50),
    systems_tested text[],
    result character varying(20),
    issues_found text,
    resolved boolean DEFAULT false,
    signed_off_by integer,
    CONSTRAINT disaster_recovery_tests_result_check CHECK (((result)::text = ANY ((ARRAY['pass'::character varying, 'fail'::character varying, 'partial'::character varying])::text[])))
);


ALTER TABLE public.disaster_recovery_tests OWNER TO postgres;

--
-- Name: disaster_recovery_tests_test_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.disaster_recovery_tests_test_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.disaster_recovery_tests_test_id_seq OWNER TO postgres;

--
-- Name: disaster_recovery_tests_test_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.disaster_recovery_tests_test_id_seq OWNED BY public.disaster_recovery_tests.test_id;


--
-- Name: ewallet_pins; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ewallet_pins (
    id bigint NOT NULL,
    transaction_id bigint,
    pin character varying(6) NOT NULL,
    is_redeemed boolean DEFAULT false,
    regenerated_by character varying(10),
    regeneration_fee numeric(10,2) DEFAULT 0.00,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    sat_purchased boolean DEFAULT false,
    sender_phone character varying(20) NOT NULL,
    recipient_phone character varying(20) NOT NULL,
    expires_at timestamp without time zone NOT NULL,
    amount numeric(15,2) NOT NULL,
    redeemed_at timestamp without time zone,
    redeemed_by character varying(255),
    generated_by bigint NOT NULL,
    sat_expires_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    sat_paid_by timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.ewallet_pins OWNER TO postgres;

--
-- Name: ewallet_pins_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.ewallet_pins_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.ewallet_pins_id_seq OWNER TO postgres;

--
-- Name: ewallet_pins_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.ewallet_pins_id_seq OWNED BY public.ewallet_pins.id;


--
-- Name: ewallet_settings; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ewallet_settings (
    id integer NOT NULL,
    expiry_minutes integer DEFAULT 1440,
    regeneration_fee numeric(12,4) DEFAULT 2.5000,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.ewallet_settings OWNER TO postgres;

--
-- Name: ewallet_settings_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.ewallet_settings_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.ewallet_settings_id_seq OWNER TO postgres;

--
-- Name: ewallet_settings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.ewallet_settings_id_seq OWNED BY public.ewallet_settings.id;


--
-- Name: ewallet_verification_log; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ewallet_verification_log (
    id bigint NOT NULL,
    wallet_id bigint,
    phone character varying(20) NOT NULL,
    amount numeric(20,4) NOT NULL,
    foreign_bank character varying(50) NOT NULL,
    session_id character varying(100) NOT NULL,
    hold_reference character varying(50) NOT NULL,
    status character varying(30) DEFAULT 'VERIFIED'::character varying,
    verified_at timestamp without time zone DEFAULT now(),
    cashout_confirmed_at timestamp without time zone
);


ALTER TABLE public.ewallet_verification_log OWNER TO postgres;

--
-- Name: ewallet_verification_log_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.ewallet_verification_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.ewallet_verification_log_id_seq OWNER TO postgres;

--
-- Name: ewallet_verification_log_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.ewallet_verification_log_id_seq OWNED BY public.ewallet_verification_log.id;


--
-- Name: external_banks; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.external_banks (
    bank_id integer NOT NULL,
    bank_name character varying(128) NOT NULL,
    swift_code character varying(64) NOT NULL,
    country character varying(64) NOT NULL,
    contact_info jsonb,
    created_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.external_banks OWNER TO postgres;

--
-- Name: external_banks_bank_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.external_banks_bank_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.external_banks_bank_id_seq OWNER TO postgres;

--
-- Name: external_banks_bank_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.external_banks_bank_id_seq OWNED BY public.external_banks.bank_id;


--
-- Name: fees; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.fees (
    fee_id integer NOT NULL,
    fee_type character varying(64) NOT NULL,
    description character varying(255) DEFAULT NULL::character varying,
    amount numeric(12,4) NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.fees OWNER TO postgres;

--
-- Name: fees_fee_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.fees_fee_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.fees_fee_id_seq OWNER TO postgres;

--
-- Name: fees_fee_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.fees_fee_id_seq OWNED BY public.fees.fee_id;


--
-- Name: financial_holds; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.financial_holds (
    id bigint NOT NULL,
    wallet_id bigint NOT NULL,
    amount numeric(20,4) NOT NULL,
    hold_reference character varying(50) NOT NULL,
    foreign_bank character varying(50) NOT NULL,
    session_id character varying(100),
    foreign_atm_id character varying(50),
    status character varying(30) DEFAULT 'HELD'::character varying,
    cashout_confirmed boolean DEFAULT false,
    failure_reason text,
    expires_at timestamp without time zone NOT NULL,
    created_at timestamp without time zone DEFAULT now(),
    released_at timestamp without time zone
);


ALTER TABLE public.financial_holds OWNER TO postgres;

--
-- Name: financial_holds_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.financial_holds_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.financial_holds_id_seq OWNER TO postgres;

--
-- Name: financial_holds_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.financial_holds_id_seq OWNED BY public.financial_holds.id;


--
-- Name: interbank_claims; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.interbank_claims (
    id bigint NOT NULL,
    sat_code character varying(50) NOT NULL,
    issuer_institution character varying(50) NOT NULL,
    amount numeric(18,2) NOT NULL,
    fee numeric(18,2) DEFAULT 0,
    net_amount numeric(18,2) NOT NULL,
    status character varying(20) DEFAULT 'PENDING'::character varying,
    created_at timestamp without time zone DEFAULT now(),
    hold_reference character varying(50)
);


ALTER TABLE public.interbank_claims OWNER TO postgres;

--
-- Name: interbank_claims_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.interbank_claims_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.interbank_claims_id_seq OWNER TO postgres;

--
-- Name: interbank_claims_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.interbank_claims_id_seq OWNED BY public.interbank_claims.id;


--
-- Name: interbank_net_positions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.interbank_net_positions (
    issuer_institution character varying(50) NOT NULL,
    total_receivable numeric(18,2) DEFAULT 0,
    last_updated timestamp without time zone DEFAULT now()
);


ALTER TABLE public.interbank_net_positions OWNER TO postgres;

--
-- Name: kyc_documents; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.kyc_documents (
    id integer NOT NULL,
    user_id integer NOT NULL,
    doc_type character varying(32) NOT NULL,
    doc_number character varying(128) DEFAULT NULL::character varying,
    doc_file character varying(255) DEFAULT NULL::character varying,
    status character varying(32) DEFAULT 'pending'::character varying,
    submitted_at timestamp without time zone DEFAULT now() NOT NULL,
    reviewed_at timestamp without time zone
);


ALTER TABLE public.kyc_documents OWNER TO postgres;

--
-- Name: kyc_documents_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.kyc_documents_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.kyc_documents_id_seq OWNER TO postgres;

--
-- Name: kyc_documents_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.kyc_documents_id_seq OWNED BY public.kyc_documents.id;


--
-- Name: ledger_accounts_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.ledger_accounts_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.ledger_accounts_id_seq OWNER TO postgres;

--
-- Name: ledger_accounts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.ledger_accounts_id_seq OWNED BY public.ledger_accounts.id;


--
-- Name: ledger_entries; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ledger_entries (
    id bigint NOT NULL,
    reference character varying(128) NOT NULL,
    debit_account character varying(64) NOT NULL,
    credit_account character varying(64) NOT NULL,
    amount numeric(20,4) NOT NULL,
    currency character varying(8) DEFAULT 'BWP'::character varying,
    notes text,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    reference_type character varying(32),
    reference_id bigint,
    narration text
);


ALTER TABLE public.ledger_entries OWNER TO postgres;

--
-- Name: ledger_entries_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.ledger_entries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.ledger_entries_id_seq OWNER TO postgres;

--
-- Name: ledger_entries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.ledger_entries_id_seq OWNED BY public.ledger_entries.id;


--
-- Name: loan_repayments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.loan_repayments (
    repayment_id bigint NOT NULL,
    loan_id bigint NOT NULL,
    amount numeric(20,4) NOT NULL,
    due_date date NOT NULL,
    status character varying(32) DEFAULT 'pending'::character varying,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    paid_at timestamp without time zone
);


ALTER TABLE public.loan_repayments OWNER TO postgres;

--
-- Name: loan_repayments_repayment_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.loan_repayments_repayment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.loan_repayments_repayment_id_seq OWNER TO postgres;

--
-- Name: loan_repayments_repayment_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.loan_repayments_repayment_id_seq OWNED BY public.loan_repayments.repayment_id;


--
-- Name: loans; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.loans (
    loan_id bigint NOT NULL,
    user_id integer NOT NULL,
    principal numeric(20,4) NOT NULL,
    interest_rate numeric(6,4) NOT NULL,
    term_months integer NOT NULL,
    status character varying(32) DEFAULT 'pending'::character varying,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.loans OWNER TO postgres;

--
-- Name: loans_loan_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.loans_loan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.loans_loan_id_seq OWNER TO postgres;

--
-- Name: loans_loan_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.loans_loan_id_seq OWNED BY public.loans.loan_id;


--
-- Name: network_fee_ledger; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.network_fee_ledger (
    id bigint NOT NULL,
    sat_code character varying(40),
    payer character varying(20),
    amount numeric(12,2),
    collected_from character varying(20),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.network_fee_ledger OWNER TO postgres;

--
-- Name: network_fee_ledger_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.network_fee_ledger_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.network_fee_ledger_id_seq OWNER TO postgres;

--
-- Name: network_fee_ledger_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.network_fee_ledger_id_seq OWNED BY public.network_fee_ledger.id;


--
-- Name: network_request_log; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.network_request_log (
    id bigint NOT NULL,
    request_id character varying(100),
    response text,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.network_request_log OWNER TO postgres;

--
-- Name: network_request_log_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.network_request_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.network_request_log_id_seq OWNER TO postgres;

--
-- Name: network_request_log_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.network_request_log_id_seq OWNED BY public.network_request_log.id;


--
-- Name: network_transactions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.network_transactions (
    id bigint NOT NULL,
    trace_id character varying(50),
    type character varying(20),
    wallet_id bigint,
    amount numeric(18,2),
    status character varying(20),
    auth_code character varying(20),
    counterparty_bank character varying(50),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.network_transactions OWNER TO postgres;

--
-- Name: network_transactions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.network_transactions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.network_transactions_id_seq OWNER TO postgres;

--
-- Name: network_transactions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.network_transactions_id_seq OWNED BY public.network_transactions.id;


--
-- Name: notifications; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.notifications (
    id bigint NOT NULL,
    user_id integer NOT NULL,
    type character varying(32) NOT NULL,
    message text NOT NULL,
    status character varying(32) DEFAULT 'pending'::character varying,
    created_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.notifications OWNER TO postgres;

--
-- Name: notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.notifications_id_seq OWNER TO postgres;

--
-- Name: notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.notifications_id_seq OWNED BY public.notifications.id;


--
-- Name: saccus_middleman; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.saccus_middleman (
    id integer NOT NULL,
    account_number character varying(64) NOT NULL,
    api_key character varying(128) NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.saccus_middleman OWNER TO postgres;

--
-- Name: saccus_middleman_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.saccus_middleman_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.saccus_middleman_id_seq OWNER TO postgres;

--
-- Name: saccus_middleman_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.saccus_middleman_id_seq OWNED BY public.saccus_middleman.id;


--
-- Name: safeguarding_register; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.safeguarding_register (
    id bigint NOT NULL,
    account_number character varying(30),
    institution_name character varying(100),
    safeguarded_amount numeric(20,2),
    recorded_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.safeguarding_register OWNER TO postgres;

--
-- Name: safeguarding_register_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.safeguarding_register_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.safeguarding_register_id_seq OWNER TO postgres;

--
-- Name: safeguarding_register_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.safeguarding_register_id_seq OWNED BY public.safeguarding_register.id;


--
-- Name: sat_tokens; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sat_tokens (
    sat_id bigint NOT NULL,
    instrument_id bigint,
    issuer_bank character varying(50),
    acquirer_network character varying(50),
    amount numeric(12,2) NOT NULL,
    expires_at timestamp without time zone NOT NULL,
    status character varying(20) DEFAULT 'ACTIVE'::character varying,
    processing boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT now(),
    used_at timestamp without time zone,
    attempts integer DEFAULT 0,
    max_attempts integer DEFAULT 3,
    last_attempt_at timestamp without time zone,
    sat_number character(12) NOT NULL,
    pin character(6) NOT NULL
);


ALTER TABLE public.sat_tokens OWNER TO postgres;

--
-- Name: sat_tokens_sat_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sat_tokens_sat_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sat_tokens_sat_id_seq OWNER TO postgres;

--
-- Name: sat_tokens_sat_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sat_tokens_sat_id_seq OWNED BY public.sat_tokens.sat_id;


--
-- Name: sessions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sessions (
    id bigint NOT NULL,
    user_id integer,
    token character varying(255) DEFAULT NULL::character varying,
    ip_address character varying(45) DEFAULT NULL::character varying,
    user_agent character varying(255) DEFAULT NULL::character varying,
    data text,
    last_activity timestamp without time zone DEFAULT now() NOT NULL,
    expires_at timestamp without time zone
);


ALTER TABLE public.sessions OWNER TO postgres;

--
-- Name: sessions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sessions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sessions_id_seq OWNER TO postgres;

--
-- Name: sessions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sessions_id_seq OWNED BY public.sessions.id;


--
-- Name: settlement_accounts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.settlement_accounts (
    settlement_account_id integer NOT NULL,
    account_name character varying(50) NOT NULL,
    account_type character varying(50) DEFAULT 'operational'::character varying NOT NULL,
    account_number character varying(20) NOT NULL,
    currency character varying(10) DEFAULT 'BWP'::character varying NOT NULL,
    balance numeric(18,4) DEFAULT 0 NOT NULL,
    is_frozen boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now()
);


ALTER TABLE public.settlement_accounts OWNER TO postgres;

--
-- Name: settlement_accounts_settlement_account_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.settlement_accounts_settlement_account_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.settlement_accounts_settlement_account_id_seq OWNER TO postgres;

--
-- Name: settlement_accounts_settlement_account_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.settlement_accounts_settlement_account_id_seq OWNED BY public.settlement_accounts.settlement_account_id;


--
-- Name: settlement_batches; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.settlement_batches (
    id bigint NOT NULL,
    issuer_institution character varying(50),
    batch_total numeric(18,2),
    status character varying(20) DEFAULT 'OPEN'::character varying,
    created_at timestamp without time zone DEFAULT now()
);


ALTER TABLE public.settlement_batches OWNER TO postgres;

--
-- Name: settlement_batches_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.settlement_batches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.settlement_batches_id_seq OWNER TO postgres;

--
-- Name: settlement_batches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.settlement_batches_id_seq OWNED BY public.settlement_batches.id;


--
-- Name: settlements; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.settlements (
    settlement_id bigint NOT NULL,
    settlement_ref character varying(50) NOT NULL,
    type character varying(32) NOT NULL,
    sat_number character(12),
    wallet_id bigint,
    amount numeric(20,4) NOT NULL,
    issuer_bank character varying(50),
    acquirer_bank character varying(50),
    status character varying(20) DEFAULT 'pending'::character varying,
    created_at timestamp without time zone DEFAULT now(),
    recipient_type character varying(20),
    recipient_id bigint
);


ALTER TABLE public.settlements OWNER TO postgres;

--
-- Name: settlements_settlement_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.settlements_settlement_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.settlements_settlement_id_seq OWNER TO postgres;

--
-- Name: settlements_settlement_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.settlements_settlement_id_seq OWNED BY public.settlements.settlement_id;


--
-- Name: swap_fee_tracking; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.swap_fee_tracking (
    id bigint NOT NULL,
    phone character varying(20) NOT NULL,
    instrument_type character varying(10) NOT NULL,
    instrument_ref bigint NOT NULL,
    fee_paid boolean DEFAULT false,
    paid_by character varying(20),
    fee_amount numeric(12,2),
    created_at timestamp without time zone DEFAULT now()
);


ALTER TABLE public.swap_fee_tracking OWNER TO postgres;

--
-- Name: swap_fee_tracking_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.swap_fee_tracking_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.swap_fee_tracking_id_seq OWNER TO postgres;

--
-- Name: swap_fee_tracking_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.swap_fee_tracking_id_seq OWNED BY public.swap_fee_tracking.id;


--
-- Name: swap_ledgers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.swap_ledgers (
    ledger_id bigint NOT NULL,
    swap_reference character varying(128) NOT NULL,
    from_participant character varying(128) NOT NULL,
    to_participant character varying(128) NOT NULL,
    from_type character varying(64) NOT NULL,
    to_type character varying(64) NOT NULL,
    from_account character varying(128) DEFAULT NULL::character varying,
    to_account character varying(128) DEFAULT NULL::character varying,
    original_amount numeric(20,4) DEFAULT 0.0000 NOT NULL,
    final_amount numeric(20,4) DEFAULT 0.0000 NOT NULL,
    swap_fee numeric(12,4) DEFAULT 0.0000 NOT NULL,
    creation_fee numeric(12,4) DEFAULT 0.0000 NOT NULL,
    admin_fee numeric(12,4) DEFAULT 0.0000 NOT NULL,
    sms_fee numeric(12,4) DEFAULT 0.0000 NOT NULL,
    currency_code character(3) DEFAULT 'BWP'::bpchar NOT NULL,
    token character varying(255) DEFAULT NULL::character varying,
    reverse_logic boolean DEFAULT false NOT NULL,
    notes text,
    status character varying(32) DEFAULT 'completed'::character varying,
    performed_by integer DEFAULT 1 NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.swap_ledgers OWNER TO postgres;

--
-- Name: swap_ledgers_ledger_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.swap_ledgers_ledger_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.swap_ledgers_ledger_id_seq OWNER TO postgres;

--
-- Name: swap_ledgers_ledger_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.swap_ledgers_ledger_id_seq OWNED BY public.swap_ledgers.ledger_id;


--
-- Name: swap_middleman; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.swap_middleman (
    id integer NOT NULL,
    account_number character varying(64) NOT NULL,
    api_key character varying(128) NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.swap_middleman OWNER TO postgres;

--
-- Name: swap_middleman_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.swap_middleman_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.swap_middleman_id_seq OWNER TO postgres;

--
-- Name: swap_middleman_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.swap_middleman_id_seq OWNED BY public.swap_middleman.id;


--
-- Name: swap_transactions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.swap_transactions (
    id bigint NOT NULL,
    ledger_id bigint NOT NULL,
    source character varying(128) NOT NULL,
    reference character varying(128) DEFAULT NULL::character varying,
    amount numeric(20,4) NOT NULL,
    currency character(3) DEFAULT 'BWP'::bpchar,
    type character varying(32) NOT NULL,
    description text,
    created_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.swap_transactions OWNER TO postgres;

--
-- Name: swap_transactions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.swap_transactions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.swap_transactions_id_seq OWNER TO postgres;

--
-- Name: swap_transactions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.swap_transactions_id_seq OWNED BY public.swap_transactions.id;


--
-- Name: transactions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.transactions (
    transaction_id bigint NOT NULL,
    user_id integer NOT NULL,
    reference character varying(128) DEFAULT NULL::character varying,
    from_account character varying(128) DEFAULT NULL::character varying,
    to_account character varying(128) DEFAULT NULL::character varying,
    external_bank_id integer,
    amount numeric(20,4) NOT NULL,
    fee_amount numeric(12,4) DEFAULT 0.0000,
    type character varying(32) NOT NULL,
    direction character varying(8) DEFAULT NULL::character varying,
    channel character varying(64) DEFAULT NULL::character varying,
    status character varying(32) DEFAULT 'pending'::character varying NOT NULL,
    notes text,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    transactions_id bigint NOT NULL,
    is_deleted boolean DEFAULT false,
    purpose character varying(255),
    beneficiary_name character varying(255),
    rapid_movement_flag boolean DEFAULT false,
    structuring_flag boolean DEFAULT false,
    unusual_behavior_flag boolean DEFAULT false,
    description text
);


ALTER TABLE public.transactions OWNER TO postgres;

--
-- Name: transactions_transaction_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.transactions_transaction_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.transactions_transaction_id_seq OWNER TO postgres;

--
-- Name: transactions_transaction_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.transactions_transaction_id_seq OWNED BY public.transactions.transaction_id;


--
-- Name: transactions_transactions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.transactions_transactions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.transactions_transactions_id_seq OWNER TO postgres;

--
-- Name: transactions_transactions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.transactions_transactions_id_seq OWNED BY public.transactions.transactions_id;


--
-- Name: trust_accounts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.trust_accounts (
    account_number character varying(30) NOT NULL,
    account_name character varying(255),
    currency character(3) DEFAULT 'BWP'::bpchar,
    status character varying(20),
    opened_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.trust_accounts OWNER TO postgres;

--
-- Name: trust_balances; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.trust_balances (
    account_number character varying(30) NOT NULL,
    available_balance numeric(20,2),
    last_updated timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.trust_balances OWNER TO postgres;

--
-- Name: trust_postings; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.trust_postings (
    id bigint NOT NULL,
    account_number character varying(30),
    reference character varying(100),
    amount numeric(20,2),
    direction character varying(10),
    channel character varying(50),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.trust_postings OWNER TO postgres;

--
-- Name: trust_postings_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.trust_postings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.trust_postings_id_seq OWNER TO postgres;

--
-- Name: trust_postings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.trust_postings_id_seq OWNED BY public.trust_postings.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.users (
    user_id integer NOT NULL,
    full_name character varying(128) NOT NULL,
    email character varying(128) NOT NULL,
    phone character varying(32) NOT NULL,
    password_hash character varying(255) NOT NULL,
    role character varying(32) DEFAULT 'customer'::character varying NOT NULL,
    kyc_status character varying(32) DEFAULT 'pending'::character varying,
    status character varying(32) DEFAULT 'active'::character varying NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    pep boolean DEFAULT false,
    sanctions_checked boolean DEFAULT false,
    last_sanctions_check timestamp without time zone
);


ALTER TABLE public.users OWNER TO postgres;

--
-- Name: users_user_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.users_user_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.users_user_id_seq OWNER TO postgres;

--
-- Name: users_user_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.users_user_id_seq OWNED BY public.users.user_id;


--
-- Name: wallet_transactions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.wallet_transactions (
    id bigint NOT NULL,
    user_id integer NOT NULL,
    wallet_id bigint NOT NULL,
    linked_pin_id bigint,
    recipient_identifier character varying(128) DEFAULT NULL::character varying,
    transaction_type character varying(64) NOT NULL,
    amount numeric(20,4) NOT NULL,
    status character varying(32) DEFAULT 'pending'::character varying NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    is_deleted boolean DEFAULT false
);


ALTER TABLE public.wallet_transactions OWNER TO postgres;

--
-- Name: wallet_transactions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.wallet_transactions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.wallet_transactions_id_seq OWNER TO postgres;

--
-- Name: wallet_transactions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.wallet_transactions_id_seq OWNED BY public.wallet_transactions.id;


--
-- Name: wallets; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.wallets (
    wallet_id bigint NOT NULL,
    user_id integer,
    phone character varying(32) NOT NULL,
    wallet_type character varying(32) NOT NULL,
    currency character(3) DEFAULT 'BWP'::bpchar NOT NULL,
    balance numeric(20,4) DEFAULT 0.0000 NOT NULL,
    is_frozen boolean DEFAULT false NOT NULL,
    status character varying(32) DEFAULT 'active'::character varying NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    held_balance numeric(20,4) DEFAULT 0.0000
);


ALTER TABLE public.wallets OWNER TO postgres;

--
-- Name: wallets_wallet_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.wallets_wallet_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.wallets_wallet_id_seq OWNER TO postgres;

--
-- Name: wallets_wallet_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.wallets_wallet_id_seq OWNED BY public.wallets.wallet_id;


--
-- Name: webhook_notifications; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.webhook_notifications (
    id bigint NOT NULL,
    reference character varying(100),
    payload jsonb,
    delivered boolean DEFAULT false,
    delivered_at timestamp without time zone
);


ALTER TABLE public.webhook_notifications OWNER TO postgres;

--
-- Name: webhook_notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.webhook_notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.webhook_notifications_id_seq OWNER TO postgres;

--
-- Name: webhook_notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.webhook_notifications_id_seq OWNED BY public.webhook_notifications.id;


--
-- Name: account_freezes freeze_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.account_freezes ALTER COLUMN freeze_id SET DEFAULT nextval('public.account_freezes_freeze_id_seq'::regclass);


--
-- Name: accounts account_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accounts ALTER COLUMN account_id SET DEFAULT nextval('public.accounts_account_id_seq'::regclass);


--
-- Name: api_keys id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.api_keys ALTER COLUMN id SET DEFAULT nextval('public.api_keys_id_seq'::regclass);


--
-- Name: atm_authorizations auth_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.atm_authorizations ALTER COLUMN auth_id SET DEFAULT nextval('public.atm_authorizations_auth_id_seq'::regclass);


--
-- Name: atm_transactions id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.atm_transactions ALTER COLUMN id SET DEFAULT nextval('public.atm_transactions_id_seq'::regclass);


--
-- Name: atms id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.atms ALTER COLUMN id SET DEFAULT nextval('public.atms_id_seq'::regclass);


--
-- Name: audit_logs id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.audit_logs ALTER COLUMN id SET DEFAULT nextval('public.audit_logs_id_seq'::regclass);


--
-- Name: bank_info id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bank_info ALTER COLUMN id SET DEFAULT nextval('public.bank_info_id_seq'::regclass);


--
-- Name: cash_instruments instrument_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cash_instruments ALTER COLUMN instrument_id SET DEFAULT nextval('public.cash_instruments_instrument_id_seq'::regclass);


--
-- Name: central_bank_link id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.central_bank_link ALTER COLUMN id SET DEFAULT nextval('public.central_bank_link_id_seq'::regclass);


--
-- Name: clearing_positions id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clearing_positions ALTER COLUMN id SET DEFAULT nextval('public.clearing_positions_id_seq'::regclass);


--
-- Name: disaster_recovery_tests test_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.disaster_recovery_tests ALTER COLUMN test_id SET DEFAULT nextval('public.disaster_recovery_tests_test_id_seq'::regclass);


--
-- Name: ewallet_pins id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ewallet_pins ALTER COLUMN id SET DEFAULT nextval('public.ewallet_pins_id_seq'::regclass);


--
-- Name: ewallet_settings id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ewallet_settings ALTER COLUMN id SET DEFAULT nextval('public.ewallet_settings_id_seq'::regclass);


--
-- Name: ewallet_verification_log id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ewallet_verification_log ALTER COLUMN id SET DEFAULT nextval('public.ewallet_verification_log_id_seq'::regclass);


--
-- Name: external_banks bank_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.external_banks ALTER COLUMN bank_id SET DEFAULT nextval('public.external_banks_bank_id_seq'::regclass);


--
-- Name: fees fee_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.fees ALTER COLUMN fee_id SET DEFAULT nextval('public.fees_fee_id_seq'::regclass);


--
-- Name: financial_holds id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.financial_holds ALTER COLUMN id SET DEFAULT nextval('public.financial_holds_id_seq'::regclass);


--
-- Name: interbank_claims id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.interbank_claims ALTER COLUMN id SET DEFAULT nextval('public.interbank_claims_id_seq'::regclass);


--
-- Name: kyc_documents id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.kyc_documents ALTER COLUMN id SET DEFAULT nextval('public.kyc_documents_id_seq'::regclass);


--
-- Name: ledger_accounts id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ledger_accounts ALTER COLUMN id SET DEFAULT nextval('public.ledger_accounts_id_seq'::regclass);


--
-- Name: ledger_entries id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ledger_entries ALTER COLUMN id SET DEFAULT nextval('public.ledger_entries_id_seq'::regclass);


--
-- Name: loan_repayments repayment_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loan_repayments ALTER COLUMN repayment_id SET DEFAULT nextval('public.loan_repayments_repayment_id_seq'::regclass);


--
-- Name: loans loan_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loans ALTER COLUMN loan_id SET DEFAULT nextval('public.loans_loan_id_seq'::regclass);


--
-- Name: network_fee_ledger id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.network_fee_ledger ALTER COLUMN id SET DEFAULT nextval('public.network_fee_ledger_id_seq'::regclass);


--
-- Name: network_request_log id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.network_request_log ALTER COLUMN id SET DEFAULT nextval('public.network_request_log_id_seq'::regclass);


--
-- Name: network_transactions id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.network_transactions ALTER COLUMN id SET DEFAULT nextval('public.network_transactions_id_seq'::regclass);


--
-- Name: notifications id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notifications ALTER COLUMN id SET DEFAULT nextval('public.notifications_id_seq'::regclass);


--
-- Name: saccus_middleman id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saccus_middleman ALTER COLUMN id SET DEFAULT nextval('public.saccus_middleman_id_seq'::regclass);


--
-- Name: safeguarding_register id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.safeguarding_register ALTER COLUMN id SET DEFAULT nextval('public.safeguarding_register_id_seq'::regclass);


--
-- Name: sat_tokens sat_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sat_tokens ALTER COLUMN sat_id SET DEFAULT nextval('public.sat_tokens_sat_id_seq'::regclass);


--
-- Name: sessions id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sessions ALTER COLUMN id SET DEFAULT nextval('public.sessions_id_seq'::regclass);


--
-- Name: settlement_accounts settlement_account_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.settlement_accounts ALTER COLUMN settlement_account_id SET DEFAULT nextval('public.settlement_accounts_settlement_account_id_seq'::regclass);


--
-- Name: settlement_batches id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.settlement_batches ALTER COLUMN id SET DEFAULT nextval('public.settlement_batches_id_seq'::regclass);


--
-- Name: settlements settlement_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.settlements ALTER COLUMN settlement_id SET DEFAULT nextval('public.settlements_settlement_id_seq'::regclass);


--
-- Name: swap_fee_tracking id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.swap_fee_tracking ALTER COLUMN id SET DEFAULT nextval('public.swap_fee_tracking_id_seq'::regclass);


--
-- Name: swap_ledgers ledger_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.swap_ledgers ALTER COLUMN ledger_id SET DEFAULT nextval('public.swap_ledgers_ledger_id_seq'::regclass);


--
-- Name: swap_middleman id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.swap_middleman ALTER COLUMN id SET DEFAULT nextval('public.swap_middleman_id_seq'::regclass);


--
-- Name: swap_transactions id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.swap_transactions ALTER COLUMN id SET DEFAULT nextval('public.swap_transactions_id_seq'::regclass);


--
-- Name: transactions transaction_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions ALTER COLUMN transaction_id SET DEFAULT nextval('public.transactions_transaction_id_seq'::regclass);


--
-- Name: transactions transactions_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions ALTER COLUMN transactions_id SET DEFAULT nextval('public.transactions_transactions_id_seq'::regclass);


--
-- Name: trust_postings id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.trust_postings ALTER COLUMN id SET DEFAULT nextval('public.trust_postings_id_seq'::regclass);


--
-- Name: users user_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users ALTER COLUMN user_id SET DEFAULT nextval('public.users_user_id_seq'::regclass);


--
-- Name: wallet_transactions id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.wallet_transactions ALTER COLUMN id SET DEFAULT nextval('public.wallet_transactions_id_seq'::regclass);


--
-- Name: wallets wallet_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.wallets ALTER COLUMN wallet_id SET DEFAULT nextval('public.wallets_wallet_id_seq'::regclass);


--
-- Name: webhook_notifications id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.webhook_notifications ALTER COLUMN id SET DEFAULT nextval('public.webhook_notifications_id_seq'::regclass);


--
-- Data for Name: account_freezes; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: accounting_closures; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: accounts; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: api_keys; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: atm_authorizations; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: atm_transactions; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: atms; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: audit_logs; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: bank_info; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: cash_instruments; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: central_bank_link; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: chart_of_accounts; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: clearing_positions; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: data_retention_policies; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: disaster_recovery_tests; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: ewallet_pins; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: ewallet_settings; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: ewallet_verification_log; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: external_banks; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: fees; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: financial_holds; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: interbank_claims; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: interbank_net_positions; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: kyc_documents; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: ledger_accounts; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: ledger_entries; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: loan_repayments; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: loans; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: network_fee_ledger; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: network_request_log; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: network_transactions; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: notifications; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: saccus_middleman; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: safeguarding_register; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: sat_tokens; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: sessions; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: settlement_accounts; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: settlement_batches; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: settlements; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: swap_fee_tracking; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: swap_ledgers; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: swap_middleman; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: swap_transactions; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: transactions; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: trust_accounts; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: trust_balances; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: trust_postings; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: wallet_transactions; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: wallets; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: webhook_notifications; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Name: account_freezes_freeze_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.account_freezes_freeze_id_seq', 1, false);


--
-- Name: accounts_account_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.accounts_account_id_seq', 8, true);


--
-- Name: api_keys_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.api_keys_id_seq', 1, true);


--
-- Name: atm_authorizations_auth_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.atm_authorizations_auth_id_seq', 1, true);


--
-- Name: atm_transactions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.atm_transactions_id_seq', 1, false);


--
-- Name: atms_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.atms_id_seq', 1, false);


--
-- Name: audit_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.audit_logs_id_seq', 1, false);


--
-- Name: bank_info_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.bank_info_id_seq', 1, false);


--
-- Name: cash_instruments_instrument_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.cash_instruments_instrument_id_seq', 14, true);


--
-- Name: central_bank_link_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.central_bank_link_id_seq', 1, false);


--
-- Name: clearing_positions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.clearing_positions_id_seq', 1, false);


--
-- Name: disaster_recovery_tests_test_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.disaster_recovery_tests_test_id_seq', 1, false);


--
-- Name: ewallet_pins_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.ewallet_pins_id_seq', 29, true);


--
-- Name: ewallet_settings_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.ewallet_settings_id_seq', 1, true);


--
-- Name: ewallet_verification_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.ewallet_verification_log_id_seq', 1, false);


--
-- Name: external_banks_bank_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.external_banks_bank_id_seq', 1, false);


--
-- Name: fees_fee_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.fees_fee_id_seq', 1, false);


--
-- Name: financial_holds_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.financial_holds_id_seq', 56, true);


--
-- Name: interbank_claims_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.interbank_claims_id_seq', 1, false);


--
-- Name: kyc_documents_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.kyc_documents_id_seq', 1, false);


--
-- Name: ledger_accounts_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.ledger_accounts_id_seq', 5, true);


--
-- Name: ledger_entries_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.ledger_entries_id_seq', 10, true);


--
-- Name: loan_repayments_repayment_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.loan_repayments_repayment_id_seq', 1, false);


--
-- Name: loans_loan_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.loans_loan_id_seq', 1, false);


--
-- Name: network_fee_ledger_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.network_fee_ledger_id_seq', 1, false);


--
-- Name: network_request_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.network_request_log_id_seq', 8, true);


--
-- Name: network_transactions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.network_transactions_id_seq', 1, false);


--
-- Name: notifications_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.notifications_id_seq', 1, false);


--
-- Name: saccus_middleman_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.saccus_middleman_id_seq', 1, true);


--
-- Name: safeguarding_register_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.safeguarding_register_id_seq', 1, false);


--
-- Name: sat_tokens_sat_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.sat_tokens_sat_id_seq', 12, true);


--
-- Name: sessions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.sessions_id_seq', 4, true);


--
-- Name: settlement_accounts_settlement_account_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.settlement_accounts_settlement_account_id_seq', 1, true);


--
-- Name: settlement_batches_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.settlement_batches_id_seq', 1, false);


--
-- Name: settlements_settlement_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.settlements_settlement_id_seq', 15, true);


--
-- Name: swap_fee_tracking_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.swap_fee_tracking_id_seq', 1, false);


--
-- Name: swap_ledgers_ledger_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.swap_ledgers_ledger_id_seq', 1, false);


--
-- Name: swap_middleman_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.swap_middleman_id_seq', 1, true);


--
-- Name: swap_transactions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.swap_transactions_id_seq', 1, false);


--
-- Name: transactions_transaction_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.transactions_transaction_id_seq', 84, true);


--
-- Name: transactions_transactions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.transactions_transactions_id_seq', 73, true);


--
-- Name: trust_postings_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.trust_postings_id_seq', 1, false);


--
-- Name: users_user_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.users_user_id_seq', 6, true);


--
-- Name: wallet_transactions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.wallet_transactions_id_seq', 3, true);


--
-- Name: wallets_wallet_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.wallets_wallet_id_seq', 4, true);


--
-- Name: webhook_notifications_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.webhook_notifications_id_seq', 1, false);


--
-- Name: account_freezes account_freezes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.account_freezes
    ADD CONSTRAINT account_freezes_pkey PRIMARY KEY (freeze_id);


--
-- Name: accounting_closures accounting_closures_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accounting_closures
    ADD CONSTRAINT accounting_closures_pkey PRIMARY KEY (closure_date);


--
-- Name: accounts accounts_account_number_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accounts
    ADD CONSTRAINT accounts_account_number_key UNIQUE (account_number);


--
-- Name: accounts accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accounts
    ADD CONSTRAINT accounts_pkey PRIMARY KEY (account_id);


--
-- Name: api_keys api_keys_api_key_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.api_keys
    ADD CONSTRAINT api_keys_api_key_key UNIQUE (api_key);


--
-- Name: api_keys api_keys_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.api_keys
    ADD CONSTRAINT api_keys_pkey PRIMARY KEY (id);


--
-- Name: atm_authorizations atm_authorizations_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.atm_authorizations
    ADD CONSTRAINT atm_authorizations_pkey PRIMARY KEY (auth_id);


--
-- Name: atm_authorizations atm_authorizations_trace_number_acquirer_bank_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.atm_authorizations
    ADD CONSTRAINT atm_authorizations_trace_number_acquirer_bank_key UNIQUE (trace_number, acquirer_bank);


--
-- Name: atm_transactions atm_transactions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.atm_transactions
    ADD CONSTRAINT atm_transactions_pkey PRIMARY KEY (id);


--
-- Name: atms atms_atm_code_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.atms
    ADD CONSTRAINT atms_atm_code_key UNIQUE (atm_code);


--
-- Name: atms atms_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.atms
    ADD CONSTRAINT atms_pkey PRIMARY KEY (id);


--
-- Name: audit_logs audit_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_pkey PRIMARY KEY (id);


--
-- Name: bank_info bank_info_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bank_info
    ADD CONSTRAINT bank_info_pkey PRIMARY KEY (id);


--
-- Name: cash_instruments cash_instruments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cash_instruments
    ADD CONSTRAINT cash_instruments_pkey PRIMARY KEY (instrument_id);


--
-- Name: central_bank_link central_bank_link_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.central_bank_link
    ADD CONSTRAINT central_bank_link_pkey PRIMARY KEY (id);


--
-- Name: chart_of_accounts chart_of_accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chart_of_accounts
    ADD CONSTRAINT chart_of_accounts_pkey PRIMARY KEY (coa_code);


--
-- Name: clearing_positions clearing_positions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clearing_positions
    ADD CONSTRAINT clearing_positions_pkey PRIMARY KEY (id);


--
-- Name: data_retention_policies data_retention_policies_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.data_retention_policies
    ADD CONSTRAINT data_retention_policies_pkey PRIMARY KEY (entity_name);


--
-- Name: disaster_recovery_tests disaster_recovery_tests_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.disaster_recovery_tests
    ADD CONSTRAINT disaster_recovery_tests_pkey PRIMARY KEY (test_id);


--
-- Name: ewallet_pins ewallet_pins_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ewallet_pins
    ADD CONSTRAINT ewallet_pins_pkey PRIMARY KEY (id);


--
-- Name: ewallet_settings ewallet_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ewallet_settings
    ADD CONSTRAINT ewallet_settings_pkey PRIMARY KEY (id);


--
-- Name: ewallet_verification_log ewallet_verification_log_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ewallet_verification_log
    ADD CONSTRAINT ewallet_verification_log_pkey PRIMARY KEY (id);


--
-- Name: external_banks external_banks_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.external_banks
    ADD CONSTRAINT external_banks_pkey PRIMARY KEY (bank_id);


--
-- Name: external_banks external_banks_swift_code_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.external_banks
    ADD CONSTRAINT external_banks_swift_code_key UNIQUE (swift_code);


--
-- Name: fees fees_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.fees
    ADD CONSTRAINT fees_pkey PRIMARY KEY (fee_id);


--
-- Name: financial_holds financial_holds_hold_reference_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.financial_holds
    ADD CONSTRAINT financial_holds_hold_reference_key UNIQUE (hold_reference);


--
-- Name: financial_holds financial_holds_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.financial_holds
    ADD CONSTRAINT financial_holds_pkey PRIMARY KEY (id);


--
-- Name: interbank_claims interbank_claims_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.interbank_claims
    ADD CONSTRAINT interbank_claims_pkey PRIMARY KEY (id);


--
-- Name: interbank_claims interbank_claims_sat_code_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.interbank_claims
    ADD CONSTRAINT interbank_claims_sat_code_key UNIQUE (sat_code);


--
-- Name: interbank_net_positions interbank_net_positions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.interbank_net_positions
    ADD CONSTRAINT interbank_net_positions_pkey PRIMARY KEY (issuer_institution);


--
-- Name: kyc_documents kyc_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.kyc_documents
    ADD CONSTRAINT kyc_documents_pkey PRIMARY KEY (id);


--
-- Name: ledger_accounts ledger_accounts_account_number_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ledger_accounts
    ADD CONSTRAINT ledger_accounts_account_number_key UNIQUE (account_number);


--
-- Name: ledger_accounts ledger_accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ledger_accounts
    ADD CONSTRAINT ledger_accounts_pkey PRIMARY KEY (id);


--
-- Name: ledger_entries ledger_entries_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ledger_entries
    ADD CONSTRAINT ledger_entries_pkey PRIMARY KEY (id);


--
-- Name: loan_repayments loan_repayments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loan_repayments
    ADD CONSTRAINT loan_repayments_pkey PRIMARY KEY (repayment_id);


--
-- Name: loans loans_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loans
    ADD CONSTRAINT loans_pkey PRIMARY KEY (loan_id);


--
-- Name: network_fee_ledger network_fee_ledger_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.network_fee_ledger
    ADD CONSTRAINT network_fee_ledger_pkey PRIMARY KEY (id);


--
-- Name: network_request_log network_request_log_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.network_request_log
    ADD CONSTRAINT network_request_log_pkey PRIMARY KEY (id);


--
-- Name: network_request_log network_request_log_request_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.network_request_log
    ADD CONSTRAINT network_request_log_request_id_key UNIQUE (request_id);


--
-- Name: network_transactions network_transactions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.network_transactions
    ADD CONSTRAINT network_transactions_pkey PRIMARY KEY (id);


--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- Name: saccus_middleman saccus_middleman_account_number_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saccus_middleman
    ADD CONSTRAINT saccus_middleman_account_number_key UNIQUE (account_number);


--
-- Name: saccus_middleman saccus_middleman_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saccus_middleman
    ADD CONSTRAINT saccus_middleman_pkey PRIMARY KEY (id);


--
-- Name: safeguarding_register safeguarding_register_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.safeguarding_register
    ADD CONSTRAINT safeguarding_register_pkey PRIMARY KEY (id);


--
-- Name: sat_tokens sat_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sat_tokens
    ADD CONSTRAINT sat_tokens_pkey PRIMARY KEY (sat_id);


--
-- Name: sessions sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_pkey PRIMARY KEY (id);


--
-- Name: sessions sessions_token_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_token_key UNIQUE (token);


--
-- Name: settlement_accounts settlement_accounts_account_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.settlement_accounts
    ADD CONSTRAINT settlement_accounts_account_name_key UNIQUE (account_name);


--
-- Name: settlement_accounts settlement_accounts_account_number_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.settlement_accounts
    ADD CONSTRAINT settlement_accounts_account_number_key UNIQUE (account_number);


--
-- Name: settlement_accounts settlement_accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.settlement_accounts
    ADD CONSTRAINT settlement_accounts_pkey PRIMARY KEY (settlement_account_id);


--
-- Name: settlement_batches settlement_batches_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.settlement_batches
    ADD CONSTRAINT settlement_batches_pkey PRIMARY KEY (id);


--
-- Name: settlements settlements_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.settlements
    ADD CONSTRAINT settlements_pkey PRIMARY KEY (settlement_id);


--
-- Name: settlements settlements_settlement_ref_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.settlements
    ADD CONSTRAINT settlements_settlement_ref_key UNIQUE (settlement_ref);


--
-- Name: swap_fee_tracking swap_fee_tracking_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.swap_fee_tracking
    ADD CONSTRAINT swap_fee_tracking_pkey PRIMARY KEY (id);


--
-- Name: swap_ledgers swap_ledgers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.swap_ledgers
    ADD CONSTRAINT swap_ledgers_pkey PRIMARY KEY (ledger_id);


--
-- Name: swap_ledgers swap_ledgers_swap_reference_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.swap_ledgers
    ADD CONSTRAINT swap_ledgers_swap_reference_key UNIQUE (swap_reference);


--
-- Name: swap_middleman swap_middleman_account_number_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.swap_middleman
    ADD CONSTRAINT swap_middleman_account_number_key UNIQUE (account_number);


--
-- Name: swap_middleman swap_middleman_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.swap_middleman
    ADD CONSTRAINT swap_middleman_pkey PRIMARY KEY (id);


--
-- Name: swap_transactions swap_transactions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.swap_transactions
    ADD CONSTRAINT swap_transactions_pkey PRIMARY KEY (id);


--
-- Name: transactions transactions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT transactions_pkey PRIMARY KEY (transaction_id);


--
-- Name: transactions transactions_transactions_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT transactions_transactions_id_key UNIQUE (transactions_id);


--
-- Name: trust_accounts trust_accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.trust_accounts
    ADD CONSTRAINT trust_accounts_pkey PRIMARY KEY (account_number);


--
-- Name: trust_balances trust_balances_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.trust_balances
    ADD CONSTRAINT trust_balances_pkey PRIMARY KEY (account_number);


--
-- Name: trust_postings trust_postings_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.trust_postings
    ADD CONSTRAINT trust_postings_pkey PRIMARY KEY (id);


--
-- Name: trust_postings trust_postings_reference_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.trust_postings
    ADD CONSTRAINT trust_postings_reference_key UNIQUE (reference);


--
-- Name: sat_tokens unique_sat_number; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sat_tokens
    ADD CONSTRAINT unique_sat_number UNIQUE (sat_number);


--
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- Name: users users_phone_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_phone_key UNIQUE (phone);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (user_id);


--
-- Name: wallet_transactions wallet_transactions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.wallet_transactions
    ADD CONSTRAINT wallet_transactions_pkey PRIMARY KEY (id);


--
-- Name: wallets wallets_phone_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.wallets
    ADD CONSTRAINT wallets_phone_key UNIQUE (phone);


--
-- Name: wallets wallets_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.wallets
    ADD CONSTRAINT wallets_pkey PRIMARY KEY (wallet_id);


--
-- Name: webhook_notifications webhook_notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.webhook_notifications
    ADD CONSTRAINT webhook_notifications_pkey PRIMARY KEY (id);


--
-- Name: webhook_notifications webhook_notifications_reference_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.webhook_notifications
    ADD CONSTRAINT webhook_notifications_reference_key UNIQUE (reference);


--
-- Name: uniq_dispense_once; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uniq_dispense_once ON public.atm_authorizations USING btree (dispense_trace);


--
-- Name: transactions no_delete_transactions; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER no_delete_transactions BEFORE DELETE ON public.transactions FOR EACH ROW EXECUTE FUNCTION public.prevent_hard_delete();


--
-- Name: atm_transactions atm_transactions_atm_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.atm_transactions
    ADD CONSTRAINT atm_transactions_atm_id_fkey FOREIGN KEY (atm_id) REFERENCES public.atms(id);


--
-- Name: cash_instruments cash_instruments_pin_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cash_instruments
    ADD CONSTRAINT cash_instruments_pin_id_fkey FOREIGN KEY (pin_id) REFERENCES public.ewallet_pins(id);


--
-- Name: cash_instruments cash_instruments_wallet_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cash_instruments
    ADD CONSTRAINT cash_instruments_wallet_id_fkey FOREIGN KEY (wallet_id) REFERENCES public.wallets(wallet_id);


--
-- Name: ewallet_pins ewallet_pins_transaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ewallet_pins
    ADD CONSTRAINT ewallet_pins_transaction_id_fkey FOREIGN KEY (transaction_id) REFERENCES public.transactions(transactions_id) ON DELETE CASCADE;


--
-- Name: ewallet_verification_log ewallet_verification_log_wallet_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ewallet_verification_log
    ADD CONSTRAINT ewallet_verification_log_wallet_id_fkey FOREIGN KEY (wallet_id) REFERENCES public.wallets(wallet_id);


--
-- Name: financial_holds financial_holds_wallet_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.financial_holds
    ADD CONSTRAINT financial_holds_wallet_id_fkey FOREIGN KEY (wallet_id) REFERENCES public.wallets(wallet_id);


--
-- Name: account_freezes fk_account_freezes_account; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.account_freezes
    ADD CONSTRAINT fk_account_freezes_account FOREIGN KEY (account_id) REFERENCES public.accounts(account_id) ON DELETE CASCADE;


--
-- Name: accounts fk_accounts_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accounts
    ADD CONSTRAINT fk_accounts_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: kyc_documents fk_kyc_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.kyc_documents
    ADD CONSTRAINT fk_kyc_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: loans fk_loans_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loans
    ADD CONSTRAINT fk_loans_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: notifications fk_notifications_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT fk_notifications_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: loan_repayments fk_repayments_loan; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loan_repayments
    ADD CONSTRAINT fk_repayments_loan FOREIGN KEY (loan_id) REFERENCES public.loans(loan_id) ON DELETE CASCADE;


--
-- Name: sessions fk_sessions_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT fk_sessions_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE SET NULL;


--
-- Name: swap_transactions fk_swap_tx_ledger; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.swap_transactions
    ADD CONSTRAINT fk_swap_tx_ledger FOREIGN KEY (ledger_id) REFERENCES public.swap_ledgers(ledger_id) ON DELETE CASCADE;


--
-- Name: wallets fk_wallets_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.wallets
    ADD CONSTRAINT fk_wallets_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: wallet_transactions fk_wtx_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.wallet_transactions
    ADD CONSTRAINT fk_wtx_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: wallet_transactions fk_wtx_wallet; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.wallet_transactions
    ADD CONSTRAINT fk_wtx_wallet FOREIGN KEY (wallet_id) REFERENCES public.wallets(wallet_id) ON DELETE CASCADE;


--
-- Name: sat_tokens sat_tokens_instrument_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sat_tokens
    ADD CONSTRAINT sat_tokens_instrument_id_fkey FOREIGN KEY (instrument_id) REFERENCES public.cash_instruments(instrument_id);


--
-- Name: settlements settlements_wallet_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.settlements
    ADD CONSTRAINT settlements_wallet_id_fkey FOREIGN KEY (wallet_id) REFERENCES public.wallets(wallet_id);


--
-- PostgreSQL database dump complete
--

\unrestrict OuEmUhSQUIVAvcoJ4H8DCGOxwyEZF11UHQTP6yOMPcRIquML91awjoSwxRY47cb

