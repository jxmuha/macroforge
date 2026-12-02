<?php
declare(strict_types=1);

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

function api_json_response($data, int $status = 200): void
{
    http_response_code($status);
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function api_db(): mysqli
{
    static $connection = null;
    if ($connection instanceof mysqli) {
        return $connection;
    }

    require __DIR__ . '/db_connect.php';
    if (!isset($conn) || !($conn instanceof mysqli)) {
        throw new RuntimeException('The XAMPP database connection is unavailable.');
    }

    $connection = $conn;

    return $connection;
}

function api_require_admin(mysqli $database): void
{
    $authorization = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
    if ($authorization === '' && function_exists('getallheaders')) {
        $headers = getallheaders();
        $authorization = $headers['Authorization'] ?? $headers['authorization'] ?? '';
    }

    if (!preg_match('/^Bearer ([a-f0-9]{64})$/i', $authorization, $matches)) {
        api_json_response(['error' => 'Admin login is required.'], 401);
    }

    $tokenHash = hash('sha256', $matches[1]);
    $statement = $database->prepare(
        'SELECT token_hash FROM api_tokens
         WHERE token_hash = ? AND expires_at > CURRENT_TIMESTAMP
           AND revoked_at IS NULL AND user_id IN
             (SELECT id FROM users WHERE is_admin = 1)'
    );
    $statement->bind_param('s', $tokenHash);
    $statement->execute();
    if ($statement->get_result()->num_rows !== 1) {
        api_json_response(['error' => 'Admin session is invalid or expired.'], 401);
    }
}

function api_require_user(mysqli $database): int
{
    $authorization = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
    if ($authorization === '' && function_exists('getallheaders')) {
        $headers = getallheaders();
        $authorization = $headers['Authorization'] ?? $headers['authorization'] ?? '';
    }

    if (!preg_match('/^Bearer ([a-f0-9]{64})$/i', $authorization, $matches)) {
        api_json_response(['error' => 'User login is required.'], 401);
    }

    $tokenHash = hash('sha256', $matches[1]);
    $statement = $database->prepare(
        'SELECT api_tokens.user_id FROM api_tokens
         INNER JOIN users ON users.id = api_tokens.user_id
         WHERE api_tokens.token_hash = ?
           AND api_tokens.expires_at > CURRENT_TIMESTAMP
           AND api_tokens.revoked_at IS NULL
           AND users.is_admin = 0
         LIMIT 1'
    );
    $statement->bind_param('s', $tokenHash);
    $statement->execute();
    $account = $statement->get_result()->fetch_assoc();
    if ($account === null) {
        api_json_response(['error' => 'User session is invalid or expired.'], 401);
    }

    return (int) $account['user_id'];
}

function api_food_record(array $row): array
{
    return [
        'id' => (int) $row['id'],
        'name' => $row['name'],
        'category' => $row['category'],
        'serving_size' => $row['serving_size'],
        'image_url' => $row['image_url'] ?? null,
        'calories' => (int) $row['calories'],
        'protein' => (float) $row['protein'],
        'carbs' => (float) $row['carbs'],
        'fat' => (float) $row['fat'],
    ];
}
