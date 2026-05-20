CREATE TABLE IF NOT EXISTS clone_note_comments (
    id CHAR(36) PRIMARY KEY,
    note_id CHAR(36) NOT NULL,
    author_user_id CHAR(36) NOT NULL,
    content VARCHAR(300) NOT NULL,
    created_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_clone_note_comments_note FOREIGN KEY (note_id) REFERENCES clone_notes(id) ON DELETE CASCADE,
    CONSTRAINT fk_clone_note_comments_author FOREIGN KEY (author_user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_clone_note_comments_note_created
    ON clone_note_comments (note_id, created_at DESC, id DESC);
