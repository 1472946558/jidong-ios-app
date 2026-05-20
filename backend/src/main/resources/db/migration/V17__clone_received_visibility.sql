ALTER TABLE clone_note_receipts
    ADD COLUMN is_hidden TINYINT(1) NOT NULL DEFAULT 0 AFTER note_id;

CREATE INDEX idx_clone_note_receipts_user_hidden_created
    ON clone_note_receipts (user_id, is_hidden, created_at DESC, id DESC);
