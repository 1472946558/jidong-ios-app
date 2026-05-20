CREATE TABLE IF NOT EXISTS user_daily_usage_counters (
  id CHAR(36) PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  feature_key VARCHAR(32) NOT NULL,
  usage_date DATE NOT NULL,
  used_count INT NOT NULL DEFAULT 0,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_user_daily_usage_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT uniq_user_daily_usage UNIQUE (user_id, feature_key, usage_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_user_daily_usage_lookup
  ON user_daily_usage_counters(user_id, feature_key, usage_date);
