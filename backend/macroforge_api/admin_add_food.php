<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    header('Allow: POST, OPTIONS');
    api_json_response(['error' => 'Use POST to add a food.'], 405);
}

$input = $_POST;
$contentType = $_SERVER['CONTENT_TYPE'] ?? '';
if (stripos($contentType, 'application/json') !== false) {
    $decoded = json_decode(file_get_contents('php://input'), true);
    if (!is_array($decoded)) {
        api_json_response(['error' => 'Request body must be valid JSON.'], 400);
    }
    $input = $decoded;
}

$name = trim((string) ($input['name'] ?? ''));
$category = trim((string) ($input['category'] ?? ''));
$servingSize = trim((string) ($input['serving_size'] ?? ''));
$calories = filter_var($input['calories'] ?? null, FILTER_VALIDATE_INT);
$protein = $input['protein'] ?? null;
$carbs = $input['carbs'] ?? null;
$fat = $input['fat'] ?? null;
$categories = ['Proteins', 'Carbs', 'Fats', 'Batch Meals'];

if ($name === '' || $servingSize === '' || !in_array($category, $categories, true)) {
    api_json_response(['error' => 'Name, serving size, and a valid category are required.'], 400);
}

if ($calories === false || $calories < 0) {
    api_json_response(['error' => 'Calories must be a non-negative integer.'], 400);
}

foreach (['protein' => $protein, 'carbs' => $carbs, 'fat' => $fat] as $label => $value) {
    if (!is_numeric($value) || (float) $value < 0) {
        api_json_response(['error' => ucfirst($label) . ' must be a non-negative number.'], 400);
    }
}

try {
    $database = api_db();
    api_require_admin($database);
    $statement = $database->prepare(
        'INSERT INTO food_items
            (name, category, serving_size, calories_per_serving,
             protein_grams, carbs_grams, fat_grams)
         VALUES (?, ?, ?, ?, ?, ?, ?)'
    );
    $protein = (float) $protein;
    $carbs = (float) $carbs;
    $fat = (float) $fat;
    $statement->bind_param(
        'sssiddd',
        $name,
        $category,
        $servingSize,
        $calories,
        $protein,
        $carbs,
        $fat
    );
    $statement->execute();

    $id = $database->insert_id;
    $select = $database->prepare(
        'SELECT id, name, category, serving_size,
                calories_per_serving AS calories,
                protein_grams AS protein, carbs_grams AS carbs, fat_grams AS fat
         FROM food_items WHERE id = ?'
    );
    $select->bind_param('i', $id);
    $select->execute();
    $food = $select->get_result()->fetch_assoc();
    if ($food === null) {
        throw new RuntimeException('Inserted food was not found.');
    }

    api_json_response(api_food_record($food), 201);
} catch (Throwable $error) {
    error_log((string) $error);
    api_json_response(['error' => 'Could not save food to the database.'], 500);
}
