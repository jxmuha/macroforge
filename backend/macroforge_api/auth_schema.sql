USE `MACRO FORGE`;

CREATE TABLE IF NOT EXISTS api_tokens (
  token_hash CHAR(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  user_id INT(11) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at DATETIME NOT NULL,
  revoked_at DATETIME DEFAULT NULL,
  PRIMARY KEY (token_hash),
  KEY idx_api_tokens_user_id (user_id),
  CONSTRAINT fk_api_tokens_user
    FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

INSERT IGNORE INTO users (full_name, email, password_hash, is_admin)
VALUES (
  'MacroForge Admin',
  'ADMIN001',
  '$2y$12$mpXPy4IN4dYEd.hqOd9Lg.oOrf6y6bCR0ptf7BGLuraCSmJWPkXLm',
  1
);
