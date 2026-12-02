USE `MACRO FORGE`;

CREATE TABLE IF NOT EXISTS daily_logs (
  id INT(11) NOT NULL AUTO_INCREMENT,
  user_id INT(11) NOT NULL,
  food_item_id INT(11) NOT NULL,
  logged_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  serving_quantity FLOAT DEFAULT 1,
  calculated_calories INT(11) NOT NULL,
  calculated_protein FLOAT NOT NULL,
  calculated_carbs FLOAT NOT NULL,
  calculated_fat FLOAT NOT NULL,
  PRIMARY KEY (id),
  KEY idx_daily_logs_user_id (user_id),
  KEY idx_daily_logs_food_item_id (food_item_id),
  CONSTRAINT fk_daily_logs_user
    FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE CASCADE,
  CONSTRAINT fk_daily_logs_food_item
    FOREIGN KEY (food_item_id) REFERENCES food_items (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS daily_log_days (
  user_id INT(11) NOT NULL,
  log_date DATE NOT NULL,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id, log_date),
  CONSTRAINT fk_daily_log_days_user
    FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;
