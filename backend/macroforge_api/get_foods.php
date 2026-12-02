<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'GET') {
    header('Allow: GET, OPTIONS');
    api_json_response(['error' => 'Use GET to list foods.'], 405);
}

try {
    $result = api_db()->query(
        'SELECT id, name, category, serving_size, image_url,
                calories_per_serving AS calories,
                protein_grams AS protein, carbs_grams AS carbs, fat_grams AS fat
         FROM food_items ORDER BY id DESC'
    );
    $foods = [];
    while ($row = $result->fetch_assoc()) {
        $foods[] = api_food_record($row);
    }
    api_json_response($foods);
} catch (Throwable $error) {
    error_log((string) $error);
    api_json_response(['error' => 'Could not load foods from the database.'], 500);
}
