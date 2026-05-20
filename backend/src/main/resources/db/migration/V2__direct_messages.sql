CREATE TABLE IF NOT EXISTS direct_messages (
  id CHAR(36) PRIMARY KEY,
  sender_user_id CHAR(36) NOT NULL,
  recipient_user_id CHAR(36) NOT NULL,
  content VARCHAR(500) NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  read_at DATETIME(3) NULL,
  CONSTRAINT fk_direct_messages_sender FOREIGN KEY (sender_user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_direct_messages_recipient FOREIGN KEY (recipient_user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_direct_messages_pair_created
  ON direct_messages(sender_user_id, recipient_user_id, created_at);

CREATE INDEX idx_direct_messages_recipient_read
  ON direct_messages(recipient_user_id, read_at, created_at);
