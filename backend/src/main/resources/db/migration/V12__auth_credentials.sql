ALTER TABLE users
  ADD COLUMN username VARCHAR(32) NULL AFTER phone,
  ADD COLUMN email VARCHAR(128) NULL AFTER username,
  ADD COLUMN password_hash VARCHAR(255) NULL AFTER email,
  ADD COLUMN password_salt VARCHAR(255) NULL AFTER password_hash,
  ADD COLUMN password_updated_at DATETIME(3) NULL AFTER password_salt,
  ADD COLUMN last_login_at DATETIME(3) NULL AFTER password_updated_at,
  ADD COLUMN auth_provider VARCHAR(32) NOT NULL DEFAULT 'phone_code' AFTER last_login_at,
  ADD COLUMN account_status VARCHAR(16) NOT NULL DEFAULT 'active' AFTER auth_provider;

UPDATE users
SET username = CONCAT('jd_', RIGHT(REPLACE(id, '-', ''), 8))
WHERE username IS NULL OR username = '';

CREATE UNIQUE INDEX idx_users_username ON users(username);
CREATE UNIQUE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_phone_account_status ON users(phone, account_status);
