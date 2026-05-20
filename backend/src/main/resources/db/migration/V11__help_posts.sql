CREATE TABLE IF NOT EXISTS help_posts (
  id CHAR(36) PRIMARY KEY,
  author_user_id CHAR(36) NOT NULL,
  category VARCHAR(32) NOT NULL,
  content TEXT NOT NULL,
  appendix VARCHAR(255) NULL,
  city VARCHAR(64) NOT NULL,
  status VARCHAR(16) NOT NULL DEFAULT 'open',
  moderation_status VARCHAR(16) NOT NULL DEFAULT 'approved',
  is_hidden_by_author TINYINT(1) NOT NULL DEFAULT 0,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  deleted_at DATETIME(3) NULL,
  CONSTRAINT fk_help_posts_author FOREIGN KEY (author_user_id) REFERENCES users(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS help_post_comments (
  id CHAR(36) PRIMARY KEY,
  help_post_id CHAR(36) NOT NULL,
  author_user_id CHAR(36) NOT NULL,
  content VARCHAR(255) NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_help_post_comments_post FOREIGN KEY (help_post_id) REFERENCES help_posts(id) ON DELETE CASCADE,
  CONSTRAINT fk_help_post_comments_author FOREIGN KEY (author_user_id) REFERENCES users(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS help_post_reports (
  id CHAR(36) PRIMARY KEY,
  reporter_user_id CHAR(36) NOT NULL,
  help_post_id CHAR(36) NOT NULL,
  reason VARCHAR(255) NOT NULL,
  status VARCHAR(16) NOT NULL DEFAULT 'open',
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_help_post_reports_user FOREIGN KEY (reporter_user_id) REFERENCES users(id) ON DELETE RESTRICT,
  CONSTRAINT fk_help_post_reports_post FOREIGN KEY (help_post_id) REFERENCES help_posts(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_help_posts_category_created
  ON help_posts(category, created_at);

CREATE INDEX idx_help_posts_author_status_updated
  ON help_posts(author_user_id, status, updated_at);

CREATE INDEX idx_help_posts_public_lookup
  ON help_posts(moderation_status, is_hidden_by_author, status, created_at);

CREATE INDEX idx_help_post_comments_post_created
  ON help_post_comments(help_post_id, created_at);

CREATE INDEX idx_help_post_reports_status
  ON help_post_reports(status, created_at);
