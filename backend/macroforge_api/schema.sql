USE `MACRO FORGE`;

ALTER TABLE food_items
  ADD COLUMN serving_size VARCHAR(120) NOT NULL DEFAULT '1 serving'
  AFTER category;
