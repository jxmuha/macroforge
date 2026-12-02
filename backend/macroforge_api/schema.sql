USE `MACRO FORGE`;

ALTER TABLE food_items
  ADD COLUMN serving_size VARCHAR(120) NOT NULL DEFAULT '1 serving'
  AFTER category,
  ADD COLUMN image_url VARCHAR(500) DEFAULT NULL
  AFTER serving_size;

INSERT INTO food_items
  (name, category, serving_size, image_url, calories_per_serving,
   protein_grams, carbs_grams, fat_grams)
VALUES
  ('Chicken Breast (grilled)', 'Proteins', '100 g', 'assets/foods/chicken.jpg', 165, 31, 0, 3.6),
  ('Eggs (boiled)', 'Proteins', '1 large', 'assets/foods/eggs.jpg', 78, 6.3, 0.6, 5.3),
  ('Lean Beef (cooked)', 'Proteins', '100 g', 'assets/foods/beef.jpg', 217, 26, 0, 12),
  ('Tilapia (grilled)', 'Proteins', '100 g', 'assets/foods/tilapia.jpg', 128, 26, 0, 2.7),
  ('White Rice (cooked)', 'Carbs', '1 cup (158 g)', 'assets/foods/rice.jpg', 205, 4.3, 45, 0.4),
  ('Rolled Oats', 'Carbs', '40 g dry', 'assets/foods/oatmeal.jpg', 150, 5, 27, 3),
  ('Banana', 'Carbs', '1 medium', 'assets/foods/banana.jpg', 105, 1.3, 27, 0.4),
  ('Avocado', 'Fats', '1/2 fruit (100 g)', 'assets/foods/avocado.jpg', 160, 2, 9, 15);
