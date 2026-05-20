ALTER TABLE users
  ADD COLUMN updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
  AFTER created_at;

UPDATE users
SET updated_at = created_at
WHERE updated_at IS NULL;

CREATE INDEX idx_posts_status_deleted_created
  ON posts(status, deleted_at, created_at, id);

CREATE INDEX idx_posts_status_deleted_city_created
  ON posts(status, deleted_at, city, created_at, id);

CREATE INDEX idx_post_likes_created_at
  ON post_likes(created_at);

CREATE INDEX idx_post_comments_created_at
  ON post_comments(created_at);
