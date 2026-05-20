CREATE TABLE IF NOT EXISTS feedback_submissions (
  id CHAR(36) NOT NULL PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  kind VARCHAR(32) NOT NULL,
  detail TEXT NOT NULL,
  context VARCHAR(32) NOT NULL,
  reference_summary VARCHAR(255) NULL,
  status VARCHAR(32) NOT NULL DEFAULT 'queued',
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  status_updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_feedback_submissions_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_feedback_submissions_user_created
  ON feedback_submissions(user_id, created_at DESC, id DESC);

CREATE INDEX idx_feedback_submissions_status
  ON feedback_submissions(status, status_updated_at DESC, id DESC);
