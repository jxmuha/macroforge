USE `MACRO FORGE`;

ALTER TABLE food_items
  ADD COLUMN serving_size VARCHAR(120) NOT NULL DEFAULT '1 serving'
  AFTER category;

INSERT INTO food_items
  (name, category, serving_size, calories_per_serving,
   protein_grams, carbs_grams, fat_grams)
VALUES
  ('Chicken Breast (grilled)', 'Proteins', '100 g', 165, 31, 0, 3.6),
  ('Eggs (boiled)', 'Proteins', '1 large', 78, 6.3, 0.6, 5.3),
  ('Omena (dried silver fish)', 'Proteins', '50 g', 150, 30, 0, 3.5),
  ('Lean Beef (cooked)', 'Proteins', '100 g', 217, 26, 0, 12),
  ('Tilapia (grilled)', 'Proteins', '100 g', 128, 26, 0, 2.7),
  ('Salmon Fillet', 'Proteins', '100 g', 208, 20, 0, 13),
  ('White Rice (cooked)', 'Carbs', '1 cup (158 g)', 205, 4.3, 45, 0.4),
  ('Ugali', 'Carbs', '1 serving (200 g)', 230, 5, 48, 1.5),
  ('Chapati', 'Carbs', '1 piece', 240, 5, 36, 8.5),
  ('Sweet Potato (boiled)', 'Carbs', '100 g', 90, 2, 21, 0.2),
  ('Rolled Oats', 'Carbs', '40 g dry', 150, 5, 27, 3),
  ('Banana', 'Carbs', '1 medium', 105, 1.3, 27, 0.4),
  ('Avocado', 'Fats', '1/2 fruit (100 g)', 160, 2, 9, 15),
  ('Peanut Butter', 'Fats', '2 tbsp (32 g)', 190, 7, 7, 16),
  ('Olive Oil', 'Fats', '1 tbsp', 119, 0, 0, 13.5),
  ('Almonds', 'Fats', '28 g', 164, 6, 6, 14),
  ('Beef Stew & Rice (batch)', 'Batch Meals', '1 bowl (350 g)', 520, 32, 55, 18),
  ('Chicken Pilau (batch)', 'Batch Meals', '1 plate (300 g)', 480, 28, 58, 14),
  ('Githeri (batch)', 'Batch Meals', '1 bowl (300 g)', 330, 14, 55, 6),
  ('Chicken & Veg Meal Prep', 'Batch Meals', '1 box (400 g)', 450, 42, 38, 14);
