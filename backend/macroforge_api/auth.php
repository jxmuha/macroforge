<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    header('Allow: POST, OPTIONS');
    api_json_response(['error' => 'Use POST to authenticate.'], 405);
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

function auth_integer($value, int $min, int $max, string $label): int
{
    $number = filter_var($value, FILTER_VALIDATE_INT);
    if ($number === false || $number < $min || $number > $max) {
        api_json_response(['error' => $label . ' is outside the allowed range.'], 400);
    }
    return $number;
}

function auth_decimal($value, float $min, float $max, string $label): float
{
    if (!is_numeric($value)) {
        api_json_response(['error' => $label . ' is outside the allowed range.'], 400);
    }
    $number = (float) $value;
    if (!is_finite($number) || $number < $min || $number > $max) {
        api_json_response(['error' => $label . ' is outside the allowed range.'], 400);
    }
    return $number;
}

function auth_issue_token(mysqli $database, int $userId, int $hours): string
{
    $token = bin2hex(random_bytes(32));
    $tokenHash = hash('sha256', $token);
    $statement = $database->prepare(
        'INSERT INTO api_tokens (token_hash, user_id, expires_at)
         VALUES (?, ?, DATE_ADD(CURRENT_TIMESTAMP, INTERVAL ? HOUR))'
    );
    $statement->bind_param('sii', $tokenHash, $userId, $hours);
    $statement->execute();

    return $token;
}

function auth_user_record(mysqli $database, int $id): array
{
    $statement = $database->prepare(
        'SELECT id, full_name, email, target_calories, target_protein,
                target_carbs, target_fat, goal, height_cm, weight_kg
         FROM users WHERE id = ? LIMIT 1'
    );
    $statement->bind_param('i', $id);
    $statement->execute();
    $user = $statement->get_result()->fetch_assoc();
    if ($user === null) {
        throw new RuntimeException('Authenticated user was not found.');
    }

    return [
        'id' => (int) $user['id'],
        'full_name' => $user['full_name'],
        'email' => $user['email'],
        'target_calories' => (int) ($user['target_calories'] ?? 2200),
        'target_protein' => (int) ($user['target_protein'] ?? 180),
        'target_carbs' => (int) ($user['target_carbs'] ?? 220),
        'target_fat' => (int) ($user['target_fat'] ?? 70),
        'goal' => $user['goal'],
        'height_cm' => (float) $user['height_cm'],
        'weight_kg' => (float) $user['weight_kg'],
    ];
}

try {
    $database = api_db();
    $action = $input['action'] ?? '';

    if ($action === 'register') {
        $name = trim((string) ($input['full_name'] ?? ''));
        $email = strtolower(trim((string) ($input['email'] ?? '')));
        $password = (string) ($input['password'] ?? '');
        if ($name === '' || strlen($name) > 100) {
            api_json_response(['error' => 'Enter a name of at most 100 characters.'], 400);
        }
        if (strlen($email) > 100 || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
            api_json_response(['error' => 'Enter a valid email address.'], 400);
        }
        if (strlen($password) < 6) {
            api_json_response(['error' => 'Password must be at least 6 characters.'], 400);
        }

        $calories = auth_integer($input['calorie_target'] ?? null, 800, 6000, 'Calories');
        $protein = auth_integer($input['protein_target'] ?? null, 0, 1000, 'Protein target');
        $carbs = auth_integer($input['carbs_target'] ?? null, 0, 1000, 'Carbohydrate target');
        $fat = auth_integer($input['fat_target'] ?? null, 0, 1000, 'Fat target');
        $goal = $input['goal'] ?? 'maintain';
        if (!is_string($goal) || !in_array($goal, ['lose', 'maintain', 'gain'], true)) {
            api_json_response(['error' => 'Choose a valid goal.'], 400);
        }
        $heightCm = auth_decimal($input['height_cm'] ?? 175, 100, 250, 'Height');
        $weightKg = auth_decimal($input['weight_kg'] ?? 75, 30, 350, 'Weight');
        $passwordHash = password_hash($password, PASSWORD_DEFAULT);

        $statement = $database->prepare(
            'INSERT INTO users
                (full_name, email, password_hash, target_calories,
                 target_protein, target_carbs, target_fat, goal, height_cm,
                 weight_kg, is_admin)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)'
        );
        $statement->bind_param(
            'sssiiiisdd',
            $name,
            $email,
            $passwordHash,
            $calories,
            $protein,
            $carbs,
            $fat,
            $goal,
            $heightCm,
            $weightKg
        );
        try {
            $statement->execute();
        } catch (mysqli_sql_exception $error) {
            if ((int) $error->getCode() === 1062) {
                api_json_response(['error' => 'An account with that email already exists.'], 409);
            }
            throw $error;
        }

        $userId = (int) $database->insert_id;
        $token = auth_issue_token($database, $userId, 24);
        api_json_response(
            ['token' => $token, 'user' => auth_user_record($database, $userId)],
            201
        );
    }

    if ($action === 'update_weight') {
        $userId = api_require_user($database);
        $weightKg = auth_decimal($input['weight_kg'] ?? null, 30, 350, 'Weight');
        $calories = array_key_exists('target_calories', $input)
            ? auth_integer($input['target_calories'], 800, 6000, 'Calories')
            : null;
        $protein = array_key_exists('target_protein', $input)
            ? auth_integer($input['target_protein'], 0, 1000, 'Protein target')
            : null;
        $carbs = array_key_exists('target_carbs', $input)
            ? auth_integer($input['target_carbs'], 0, 1000, 'Carbohydrate target')
            : null;
        $fat = array_key_exists('target_fat', $input)
            ? auth_integer($input['target_fat'], 0, 1000, 'Fat target')
            : null;

        $statement = $database->prepare(
            'UPDATE users
             SET weight_kg = ?,
                 target_calories = COALESCE(?, target_calories),
                 target_protein = COALESCE(?, target_protein),
                 target_carbs = COALESCE(?, target_carbs),
                 target_fat = COALESCE(?, target_fat)
             WHERE id = ?'
        );
        $statement->bind_param(
            'diiiii',
            $weightKg,
            $calories,
            $protein,
            $carbs,
            $fat,
            $userId
        );
        $statement->execute();
        api_json_response(['user' => auth_user_record($database, $userId)]);
    }

    if ($action === 'login' || $action === 'admin_login') {
        $isAdmin = $action === 'admin_login';
        $identity = trim((string) ($input[$isAdmin ? 'admin_id' : 'email'] ?? ''));
        $password = (string) ($input[$isAdmin ? 'passcode' : 'password'] ?? '');
        if ($identity === '' || $password === '') {
            api_json_response(['error' => 'Enter your login and password.'], 400);
        }
        $identity = $isAdmin ? strtoupper($identity) : strtolower($identity);

        $statement = $database->prepare(
            'SELECT id, password_hash FROM users
             WHERE email = ? AND is_admin = ? LIMIT 1'
        );
        $adminFlag = $isAdmin ? 1 : 0;
        $statement->bind_param('si', $identity, $adminFlag);
        $statement->execute();
        $account = $statement->get_result()->fetch_assoc();
        if ($account === null || !password_verify($password, $account['password_hash'])) {
            api_json_response(['error' => 'Invalid login or password.'], 401);
        }

        $user = auth_user_record($database, (int) $account['id']);
        if (!$isAdmin) {
            $token = auth_issue_token($database, (int) $account['id'], 24);
            api_json_response(['token' => $token, 'user' => $user]);
        }

        $token = auth_issue_token($database, (int) $account['id'], 8);

        api_json_response(['token' => $token, 'user' => $user]);
    }

    api_json_response(['error' => 'Unknown authentication action.'], 400);
} catch (Throwable $error) {
    error_log((string) $error);
    api_json_response(['error' => 'Authentication request failed.'], 500);
}
