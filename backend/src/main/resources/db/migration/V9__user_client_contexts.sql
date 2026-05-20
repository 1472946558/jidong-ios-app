CREATE TABLE IF NOT EXISTS user_client_contexts (
  user_id CHAR(36) PRIMARY KEY,
  device_id VARCHAR(64) NULL,
  platform VARCHAR(32) NOT NULL DEFAULT 'ios',
  app_version VARCHAR(32) NULL,
  location_permission VARCHAR(16) NOT NULL DEFAULT 'unknown',
  notification_permission VARCHAR(16) NOT NULL DEFAULT 'unknown',
  photo_permission VARCHAR(16) NOT NULL DEFAULT 'unknown',
  camera_permission VARCHAR(16) NOT NULL DEFAULT 'unknown',
  latitude DECIMAL(10,7) NULL,
  longitude DECIMAL(10,7) NULL,
  location_accuracy_meters INT NULL,
  city_snapshot VARCHAR(64) NULL,
  push_token VARCHAR(255) NULL,
  last_located_at DATETIME(3) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_user_client_contexts_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_user_client_contexts_city_updated
  ON user_client_contexts(city_snapshot, updated_at);
