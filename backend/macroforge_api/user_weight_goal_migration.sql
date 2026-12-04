USE `MACRO FORGE`;

ALTER TABLE users
  ADD COLUMN goal VARCHAR(20) NOT NULL DEFAULT 'maintain',
  ADD COLUMN height_cm DECIMAL(5,1) NOT NULL DEFAULT 175.0,
  ADD COLUMN weight_kg DECIMAL(5,1) NOT NULL DEFAULT 75.0,
  ADD CONSTRAINT chk_users_goal
    CHECK (goal IN ('lose', 'maintain', 'gain'));
