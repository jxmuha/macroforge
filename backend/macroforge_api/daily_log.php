<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

function daily_log_date($value): string
{
    if (
        !is_string($value) ||
        !preg_match('/^(\d{4})-(\d{2})-(\d{2})$/', $value, $parts) ||
        !checkdate((int) $parts[2], (int) $parts[3], (int) $parts[1])
    ) {
        api_json_response(['error' => 'A valid YYYY-MM-DD date is required.'], 400);
    }

    return $value;
}

function daily_log_entries($entries, string $date): array
{
    if (!is_array($entries) || count($entries) > 500) {
        api_json_response(['error' => 'The daily log must contain at most 500 entries.'], 400);
    }

    $cleanEntries = [];
    foreach ($entries as $entry) {
        if (!is_array($entry) || !is_array($entry['food'] ?? null)) {
            api_json_response(['error' => 'A daily log entry has an invalid shape.'], 400);
        }

        $foodId = filter_var(
            $entry['food']['id'] ?? null,
            FILTER_VALIDATE_INT
        );
        $servings = $entry['servings'] ?? null;
        $loggedAt = $entry['logged_at'] ?? null;
        if (
            $foodId === false || $foodId < 1 ||
            !is_numeric($servings) || !is_finite((float) $servings) ||
            (float) $servings <= 0 || (float) $servings > 20 ||
            !is_string($loggedAt) ||
            !preg_match(
                '/^\d{4}-\d{2}-\d{2}T(\d{2}:\d{2}:\d{2})(?:\.\d+)?$/',
                $loggedAt,
                $timeParts
            ) ||
            substr($loggedAt, 0, 10) !== $date
        ) {
            api_json_response(['error' => 'A daily log entry contains invalid values.'], 400);
        }

        $timestamp = DateTimeImmutable::createFromFormat(
            '!Y-m-d H:i:s',
            $date . ' ' . $timeParts[1]
        );
        $parseErrors = DateTimeImmutable::getLastErrors();
        if (
            $timestamp === false ||
            ($parseErrors !== false &&
                ($parseErrors['warning_count'] > 0 || $parseErrors['error_count'] > 0))
        ) {
            api_json_response(['error' => 'A daily log entry has an invalid time.'], 400);
        }

        $cleanEntries[] = [
            'food_id' => (int) $foodId,
            'servings' => (float) $servings,
            'logged_at' => $timestamp->format('Y-m-d H:i:s'),
        ];
    }

    return $cleanEntries;
}

$method = $_SERVER['REQUEST_METHOD'] ?? '';
if (!in_array($method, ['GET', 'PUT'], true)) {
    header('Allow: GET, PUT, OPTIONS');
    api_json_response(['error' => 'Use GET or PUT to access the daily log.'], 405);
}

$body = [];
if ($method === 'PUT') {
    $contentType = $_SERVER['CONTENT_TYPE'] ?? '';
    if (stripos($contentType, 'application/json') === false) {
        api_json_response(['error' => 'Daily log updates must use JSON.'], 415);
    }
    $decoded = json_decode(file_get_contents('php://input'), true);
    if (!is_array($decoded)) {
        api_json_response(['error' => 'Request body must be valid JSON.'], 400);
    }
    $body = $decoded;
}

$date = daily_log_date(
    $method === 'GET' ? ($_GET['date'] ?? null) : ($body['date'] ?? null)
);

try {
    $database = api_db();
    $userId = api_require_user($database);

    if ($method === 'GET') {
        $statement = $database->prepare(
            'SELECT daily_logs.id AS log_id, daily_logs.logged_at,
                    daily_logs.serving_quantity, daily_logs.calculated_calories,
                    daily_logs.calculated_protein, daily_logs.calculated_carbs,
                    daily_logs.calculated_fat, food_items.id, food_items.name,
                    food_items.category, food_items.serving_size,
                    food_items.calories_per_serving AS calories,
                    food_items.protein_grams AS protein,
                    food_items.carbs_grams AS carbs,
                    food_items.fat_grams AS fat, food_items.image_url
             FROM daily_logs
             INNER JOIN food_items ON food_items.id = daily_logs.food_item_id
             WHERE daily_logs.user_id = ? AND DATE(daily_logs.logged_at) = ?
             ORDER BY daily_logs.logged_at DESC, daily_logs.id DESC'
        );
        $statement->bind_param('is', $userId, $date);
        $statement->execute();
        $result = $statement->get_result();
        $entries = [];
        while ($row = $result->fetch_assoc()) {
            $entries[] = [
                'id' => 'log_' . (int) $row['log_id'],
                'food' => api_food_record($row),
                'servings' => (float) $row['serving_quantity'],
                'logged_at' => str_replace(' ', 'T', $row['logged_at']),
                'calculated_calories' => (int) $row['calculated_calories'],
                'calculated_protein' => (float) $row['calculated_protein'],
                'calculated_carbs' => (float) $row['calculated_carbs'],
                'calculated_fat' => (float) $row['calculated_fat'],
            ];
        }

        $dayStatement = $database->prepare(
            'SELECT user_id FROM daily_log_days
             WHERE user_id = ? AND log_date = ? LIMIT 1'
        );
        $dayStatement->bind_param('is', $userId, $date);
        $dayStatement->execute();
        $exists = $dayStatement->get_result()->num_rows > 0 || count($entries) > 0;

        api_json_response([
            'date' => $date,
            'exists' => $exists,
            'entries' => $entries,
        ]);
    }

    $entries = daily_log_entries($body['entries'] ?? null, $date);
    $database->begin_transaction();

    $dayStatement = $database->prepare(
        'INSERT INTO daily_log_days (user_id, log_date)
         VALUES (?, ?)
         ON DUPLICATE KEY UPDATE updated_at = CURRENT_TIMESTAMP'
    );
    $dayStatement->bind_param('is', $userId, $date);
    $dayStatement->execute();

    $deleteStatement = $database->prepare(
        'DELETE FROM daily_logs WHERE user_id = ? AND DATE(logged_at) = ?'
    );
    $deleteStatement->bind_param('is', $userId, $date);
    $deleteStatement->execute();

    $foodStatement = $database->prepare(
        'SELECT calories_per_serving, protein_grams, carbs_grams, fat_grams
         FROM food_items WHERE id = ? LIMIT 1'
    );
    $insertStatement = $database->prepare(
        'INSERT INTO daily_logs
            (user_id, food_item_id, logged_at, serving_quantity,
             calculated_calories, calculated_protein,
             calculated_carbs, calculated_fat)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)'
    );

    foreach ($entries as $entry) {
        $foodId = $entry['food_id'];
        $foodStatement->bind_param('i', $foodId);
        $foodStatement->execute();
        $food = $foodStatement->get_result()->fetch_assoc();
        if ($food === null) {
            $database->rollback();
            api_json_response(['error' => 'A food in the daily log no longer exists.'], 400);
        }

        $servings = $entry['servings'];
        $calories = (int) round((int) $food['calories_per_serving'] * $servings);
        $protein = (float) $food['protein_grams'] * $servings;
        $carbs = (float) $food['carbs_grams'] * $servings;
        $fat = (float) $food['fat_grams'] * $servings;
        $loggedAt = $entry['logged_at'];
        $insertStatement->bind_param(
            'iisdiddd',
            $userId,
            $foodId,
            $loggedAt,
            $servings,
            $calories,
            $protein,
            $carbs,
            $fat
        );
        $insertStatement->execute();
    }

    $database->commit();
    api_json_response(['date' => $date, 'saved' => true]);
} catch (Throwable $error) {
    if (isset($database) && $database instanceof mysqli) {
        $database->rollback();
    }
    error_log((string) $error);
    api_json_response(['error' => 'Could not access the daily log.'], 500);
}
