CREATE TABLE IF NOT EXISTS clone_note_receipts (
    id CHAR(36) PRIMARY KEY,
    user_id CHAR(36) NOT NULL,
    note_id CHAR(36) NOT NULL,
    created_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_clone_note_receipts_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_clone_note_receipts_note FOREIGN KEY (note_id) REFERENCES clone_notes(id) ON DELETE CASCADE,
    CONSTRAINT uniq_clone_note_receipts_user_note UNIQUE (user_id, note_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_clone_note_receipts_user_created
    ON clone_note_receipts (user_id, created_at DESC, id DESC);
