USE `MACRO FORGE`;

ALTER TABLE food_items
  ADD COLUMN image_url VARCHAR(500) DEFAULT NULL
  AFTER serving_size;

DELETE FROM food_items
WHERE (name, category, serving_size, calories_per_serving) IN (
  ('Omena (dried silver fish)', 'Proteins', '50 g', 150),
  ('Salmon Fillet', 'Proteins', '100 g', 208),
  ('Ugali', 'Carbs', '1 serving (200 g)', 230),
  ('Chapati', 'Carbs', '1 piece', 240),
  ('Sweet Potato (boiled)', 'Carbs', '100 g', 90),
  ('Peanut Butter', 'Fats', '2 tbsp (32 g)', 190),
  ('Olive Oil', 'Fats', '1 tbsp', 119),
  ('Almonds', 'Fats', '28 g', 164),
  ('Beef Stew & Rice (batch)', 'Batch Meals', '1 bowl (350 g)', 520),
  ('Chicken Pilau (batch)', 'Batch Meals', '1 plate (300 g)', 480),
  ('Githeri (batch)', 'Batch Meals', '1 bowl (300 g)', 330),
  ('Chicken & Veg Meal Prep', 'Batch Meals', '1 box (400 g)', 450)
);

UPDATE food_items
SET image_url = CASE name
  WHEN 'Chicken Breast (grilled)' THEN 'assets/foods/chicken.jpg'
  WHEN 'Eggs (boiled)' THEN 'assets/foods/eggs.jpg'
  WHEN 'Lean Beef (cooked)' THEN 'assets/foods/beef.jpg'
  WHEN 'Tilapia (grilled)' THEN 'assets/foods/tilapia.jpg'
  WHEN 'White Rice (cooked)' THEN 'assets/foods/rice.jpg'
  WHEN 'Rolled Oats' THEN 'assets/foods/oatmeal.jpg'
  WHEN 'Banana' THEN 'assets/foods/banana.jpg'
  WHEN 'Avocado' THEN 'assets/foods/avocado.jpg'
END
WHERE name IN (
  'Chicken Breast (grilled)', 'Eggs (boiled)', 'Lean Beef (cooked)',
  'Tilapia (grilled)', 'White Rice (cooked)', 'Rolled Oats', 'Banana',
  'Avocado'
);

INSERT INTO food_items
  (name, category, serving_size, image_url, calories_per_serving,
   protein_grams, carbs_grams, fat_grams)
SELECT foods.name, foods.category, foods.serving_size, foods.image_url,
       foods.calories, foods.protein, foods.carbs, foods.fat
FROM (
  SELECT 'Chicken Breast (grilled)' AS name, 'Proteins' AS category,
         '100 g' AS serving_size, 'assets/foods/chicken.jpg' AS image_url,
         165 AS calories, 31 AS protein, 0 AS carbs, 3.6 AS fat
  UNION ALL SELECT 'Eggs (boiled)', 'Proteins', '1 large', 'assets/foods/eggs.jpg',
         78, 6.3, 0.6, 5.3
  UNION ALL SELECT 'Lean Beef (cooked)', 'Proteins', '100 g', 'assets/foods/beef.jpg',
         217, 26, 0, 12
  UNION ALL SELECT 'Tilapia (grilled)', 'Proteins', '100 g', 'assets/foods/tilapia.jpg',
         128, 26, 0, 2.7
  UNION ALL SELECT 'White Rice (cooked)', 'Carbs', '1 cup (158 g)', 'assets/foods/rice.jpg',
         205, 4.3, 45, 0.4
  UNION ALL SELECT 'Rolled Oats', 'Carbs', '40 g dry', 'assets/foods/oatmeal.jpg',
         150, 5, 27, 3
  UNION ALL SELECT 'Banana', 'Carbs', '1 medium', 'assets/foods/banana.jpg',
         105, 1.3, 27, 0.4
  UNION ALL SELECT 'Avocado', 'Fats', '1/2 fruit (100 g)', 'assets/foods/avocado.jpg',
         160, 2, 9, 15
) AS foods
WHERE NOT EXISTS (
  SELECT 1 FROM food_items existing WHERE existing.name = foods.name
);
