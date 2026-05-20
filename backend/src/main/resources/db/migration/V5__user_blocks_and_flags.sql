CREATE TABLE IF NOT EXISTS user_blocks (
  id CHAR(36) PRIMARY KEY,
  owner_user_id CHAR(36) NOT NULL,
  blocked_user_id CHAR(36) NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_user_blocks_owner FOREIGN KEY (owner_user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_user_blocks_blocked FOREIGN KEY (blocked_user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT uniq_user_blocks_owner_blocked UNIQUE (owner_user_id, blocked_user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS user_status_flags (
  id CHAR(36) PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  is_banned TINYINT(1) NOT NULL DEFAULT 0,
  is_chat_blocked TINYINT(1) NOT NULL DEFAULT 0,
  risk_level VARCHAR(32) NOT NULL DEFAULT 'normal',
  note VARCHAR(255) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_user_status_flags_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT uniq_user_status_flags_user UNIQUE (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_user_blocks_owner
  ON user_blocks(owner_user_id);

CREATE INDEX idx_user_status_flags_banned
  ON user_status_flags(is_banned, is_chat_blocked);
