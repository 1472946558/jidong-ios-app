ALTER TABLE sessions
  ADD COLUMN id CHAR(36) NULL FIRST,
  ADD COLUMN device_id VARCHAR(64) NULL AFTER user_id,
  ADD COLUMN platform VARCHAR(32) NOT NULL DEFAULT 'unknown' AFTER device_id,
  ADD COLUMN app_version VARCHAR(32) NULL AFTER platform,
  ADD COLUMN location_label VARCHAR(64) NULL AFTER app_version,
  ADD COLUMN notifications_enabled TINYINT(1) NOT NULL DEFAULT 0 AFTER location_label,
  ADD COLUMN revoked_reason VARCHAR(32) NULL AFTER revoked_at;

UPDATE sessions
SET id = UUID()
WHERE id IS NULL OR id = '';

ALTER TABLE sessions
  DROP PRIMARY KEY,
  CHANGE COLUMN token token_hash CHAR(64) NOT NULL,
  ADD PRIMARY KEY (id);

UPDATE sessions
SET token_hash = LOWER(SHA2(token_hash, 256));

CREATE UNIQUE INDEX idx_sessions_token_hash ON sessions(token_hash);
CREATE INDEX idx_sessions_user_last_seen ON sessions(user_id, last_seen_at);
CREATE INDEX idx_sessions_device_id ON sessions(device_id);
