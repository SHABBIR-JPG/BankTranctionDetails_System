-- Run once:  psql -d bank -f schema.sql
CREATE TABLE accounts (
    id             BIGSERIAL PRIMARY KEY,
    username       VARCHAR(255) NOT NULL UNIQUE,
    password_hash  VARCHAR(255) NOT NULL,
    account_number VARCHAR(255) NOT NULL UNIQUE,
    balance        NUMERIC(19,2) NOT NULL DEFAULT 0 CHECK (balance >= 0),
    admin          BOOLEAN NOT NULL DEFAULT FALSE,
    frozen         BOOLEAN NOT NULL DEFAULT FALSE,
    token          VARCHAR(255)
);

CREATE TABLE transactions (
    id           BIGSERIAL PRIMARY KEY,
    from_account VARCHAR(255),
    to_account   VARCHAR(255),
    amount       NUMERIC(19,2) NOT NULL CHECK (amount > 0),
    type         VARCHAR(255),
    created_at   TIMESTAMPTZ(6) DEFAULT now()
);

CREATE INDEX idx_txn_from ON transactions(from_account);
CREATE INDEX idx_txn_to ON transactions(to_account);
