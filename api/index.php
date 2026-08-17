<?php
/**
 * Fantasy VM — API Router
 * Handles all cartridge CRUD, community, and user actions.
 * Vanilla PHP, PDO SQLite. Zero dependencies.
 */
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

require_once __DIR__ . '/../sqlite/schema.php';

// Initialize database
$dbPath = __DIR__ . '/../sqlite/fantasyvm.db';
$isNew = !file_exists($dbPath);
$db = fantasyvm_init_db($dbPath);

// Seed demo cartridges if fresh
if ($isNew) {
    seed_demo_data($db);
}

// Route parsing
$method = $_SERVER['REQUEST_METHOD'];
$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$path = str_replace('/api/', '', $path);
$path = trim($path, '/');
$segments = explode('/', $path);

$resource = $segments[0] ?? '';
$id = $segments[1] ?? null;

// Dispatch
try {
    switch ($resource) {
        case 'cartridges':
            handle_cartridges($db, $method, $id);
            break;
        case 'cartridge':
            handle_cartridge_single($db, $method, $id);
            break;
        case 'community':
            handle_community($db, $method);
            break;
        case 'comments':
        case 'comment':
            handle_comment($db, $method, $id);
            break;
        case 'likes':
        case 'like':
            handle_like($db, $method, $id);
            break;
        case 'upload':
            handle_upload($db, $method);
            break;
        case 'health':
            echo json_encode(['status' => 'ok', 'time' => time()]);
            break;
        default:
            http_response_code(404);
            echo json_encode(['error' => 'Endpoint not found']);
    }
} catch (Exception $e) {
    http_response_code(500);
    echo json_encode(['error' => $e->getMessage()]);
}

// ═══════════════════════════════════════════
// Cartridge Handlers
// ═══════════════════════════════════════════

function handle_cartridges($db, $method, $id) {
    if ($method === 'GET') {
        $type = $_GET['type'] ?? 'all';
        $sort = $_GET['sort'] ?? 'newest';
        $limit = min((int)($_GET['limit'] ?? 20), 100);
        $offset = (int)($_GET['offset'] ?? 0);

        $where = 'WHERE is_public = 1';
        $params = [];

        if ($type !== 'all') {
            $where .= ' AND type = :type';
            $params[':type'] = $type;
        }

        $orderBy = match($sort) {
            'popular' => 'plays DESC',
            'likes' => 'likes DESC',
            'title' => 'title ASC',
            'newest' => 'created_at DESC',
            default => 'created_at DESC'
        };

        $stmt = $db->prepare("
            SELECT id, slug, title, author, type, description,
                   plays, likes, thumbnail, created_at, updated_at
            FROM cartridges
            $where
            ORDER BY $orderBy
            LIMIT :limit OFFSET :offset
        ");

        foreach ($params as $k => $v) {
            $stmt->bindValue($k, $v);
        }
        $stmt->bindValue(':limit', $limit, PDO::PARAM_INT);
        $stmt->bindValue(':offset', $offset, PDO::PARAM_INT);
        $stmt->execute();

        $cartridges = $stmt->fetchAll(PDO::FETCH_ASSOC);

        echo json_encode([
            'cartridges' => $cartridges,
            'count' => count($cartridges),
            'offset' => $offset,
            'limit' => $limit
        ]);
    } elseif ($method === 'POST') {
        $data = json_decode(file_get_contents('php://input'), true);
        if (!$data || empty($data['title'])) {
            http_response_code(400);
            echo json_encode(['error' => 'Title is required']);
            return;
        }

        $slug = $data['slug'] ?? slugify($data['title']);

        $stmt = $db->prepare("
            INSERT INTO cartridges (slug, title, author, type, description, code, is_public)
            VALUES (:slug, :title, :author, :type, :description, :code, :is_public)
        ");

        $stmt->execute([
            ':slug' => $slug,
            ':title' => $data['title'],
            ':author' => $data['author'] ?? 'Anonymous',
            ':type' => $data['type'] ?? '2d',
            ':description' => $data['description'] ?? '',
            ':code' => $data['code'] ?? '',
            ':is_public' => ($data['is_public'] ?? false) ? 1 : 0
        ]);

        $id = $db->lastInsertId();
        echo json_encode(['id' => $id, 'slug' => $slug, 'message' => 'Cartridge created']);
    }
}

function handle_cartridge_single($db, $method, $id) {
    if (!$id) {
        http_response_code(400);
        echo json_encode(['error' => 'ID or slug required']);
        return;
    }

    if ($method === 'GET') {
        if (is_numeric($id)) {
            $stmt = $db->prepare("SELECT * FROM cartridges WHERE id = :id");
        } else {
            $stmt = $db->prepare("SELECT * FROM cartridges WHERE slug = :id");
        }
        $stmt->execute([':id' => $id]);
        $cart = $stmt->fetch(PDO::FETCH_ASSOC);

        if (!$cart) {
            http_response_code(404);
            echo json_encode(['error' => 'Cartridge not found']);
            return;
        }

        // Increment play count
        $db->prepare("UPDATE cartridges SET plays = plays + 1 WHERE id = :id")
           ->execute([':id' => $cart['id']]);

        $cart['plays']++;

        // Decode JSON fields
        $cart['sprites'] = json_decode($cart['sprites'], true) ?? [];
        $cart['maps'] = json_decode($cart['maps'], true) ?? [];
        $cart['sounds'] = json_decode($cart['sounds'], true) ?? [];

        echo json_encode($cart);
    } elseif ($method === 'PUT') {
        $data = json_decode(file_get_contents('php://input'), true);
        if (!$data) {
            http_response_code(400);
            echo json_encode(['error' => 'Invalid data']);
            return;
        }

        $fields = [];
        $params = [':id' => $id];

        foreach (['title', 'author', 'type', 'description', 'code', 'sprites', 'maps', 'sounds', 'thumbnail', 'ir_json'] as $field) {
            if (isset($data[$field])) {
                $fields[] = "$field = :$field";
                $params[":$field"] = is_array($data[$field]) ? json_encode($data[$field]) : $data[$field];
            }
        }

        if (isset($data['is_public'])) {
            $fields[] = "is_public = :is_public";
            $params[':is_public'] = $data['is_public'] ? 1 : 0;
        }

        if (empty($fields)) {
            http_response_code(400);
            echo json_encode(['error' => 'No fields to update']);
            return;
        }

        $fields[] = "updated_at = CURRENT_TIMESTAMP";

        if (is_numeric($id)) {
            $sql = "UPDATE cartridges SET " . implode(', ', $fields) . " WHERE id = :id";
        } else {
            $sql = "UPDATE cartridges SET " . implode(', ', $fields) . " WHERE slug = :id";
        }

        $stmt = $db->prepare($sql);
        $stmt->execute($params);

        echo json_encode(['message' => 'Cartridge updated']);
    } elseif ($method === 'DELETE') {
        if (is_numeric($id)) {
            $stmt = $db->prepare("DELETE FROM cartridges WHERE id = :id");
        } else {
            $stmt = $db->prepare("DELETE FROM cartridges WHERE slug = :id");
        }
        $stmt->execute([':id' => $id]);

        echo json_encode(['message' => 'Cartridge deleted']);
    }
}

// ═══════════════════════════════════════════
// Community Handlers
// ═══════════════════════════════════════════

function handle_community($db, $method) {
    if ($method !== 'GET') {
        http_response_code(405);
        echo json_encode(['error' => 'Method not allowed']);
        return;
    }

    $action = $_GET['action'] ?? 'feed';

    switch ($action) {
        case 'feed':
            $stmt = $db->query("
                SELECT id, slug, title, author, type, plays, likes, thumbnail, created_at
                FROM cartridges
                WHERE is_public = 1
                ORDER BY created_at DESC
                LIMIT 24
            ");
            echo json_encode(['cartridges' => $stmt->fetchAll(PDO::FETCH_ASSOC)]);
            break;

        case 'trending':
            $stmt = $db->query("
                SELECT id, slug, title, author, type, plays, likes, thumbnail, created_at
                FROM cartridges
                WHERE is_public = 1
                ORDER BY plays DESC, likes DESC
                LIMIT 12
            ");
            echo json_encode(['cartridges' => $stmt->fetchAll(PDO::FETCH_ASSOC)]);
            break;

        case 'stats':
            $stats = [];
            $stats['total'] = $db->query("SELECT COUNT(*) FROM cartridges")->fetchColumn();
            $stats['public'] = $db->query("SELECT COUNT(*) FROM cartridges WHERE is_public = 1")->fetchColumn();
            $stats['total_plays'] = $db->query("SELECT COALESCE(SUM(plays), 0) FROM cartridges")->fetchColumn();
            $stats['total_likes'] = $db->query("SELECT COALESCE(SUM(likes), 0) FROM cartridges")->fetchColumn();
            echo json_encode($stats);
            break;

        default:
            http_response_code(400);
            echo json_encode(['error' => 'Unknown action']);
    }
}

// ═══════════════════════════════════════════
// Comment Handler
// ═══════════════════════════════════════════

function handle_comment($db, $method, $id) {
    if ($method === 'GET') {
        $cartId = $id ?? $_GET['cartridge_id'] ?? null;
        if (!$cartId) {
            http_response_code(400);
            echo json_encode(['error' => 'cartridge_id required']);
            return;
        }

        $stmt = $db->prepare("
            SELECT c.*, u.username
            FROM comments c
            LEFT JOIN users u ON c.user_id = u.id
            WHERE c.cartridge_id = :cart_id
            ORDER BY c.created_at DESC
        ");
        $stmt->execute([':cart_id' => $cartId]);

        echo json_encode(['comments' => $stmt->fetchAll(PDO::FETCH_ASSOC)]);
    } elseif ($method === 'POST') {
        $data = json_decode(file_get_contents('php://input'), true);
        if (!$data || empty($data['cartridge_id']) || empty($data['body'])) {
            http_response_code(400);
            echo json_encode(['error' => 'cartridge_id and body required']);
            return;
        }

        $stmt = $db->prepare("
            INSERT INTO comments (cartridge_id, user_id, body)
            VALUES (:cart_id, :user_id, :body)
        ");
        $stmt->execute([
            ':cart_id' => $data['cartridge_id'],
            ':user_id' => $data['user_id'] ?? 0,
            ':body' => $data['body']
        ]);

        echo json_encode(['id' => $db->lastInsertId(), 'message' => 'Comment added']);
    } elseif ($method === 'DELETE') {
        if (!$id) {
            http_response_code(400);
            echo json_encode(['error' => 'Comment ID required']);
            return;
        }

        $db->prepare("DELETE FROM comments WHERE id = :id")->execute([':id' => $id]);
        echo json_encode(['message' => 'Comment deleted']);
    }
}

// ═══════════════════════════════════════════
// Like Handler
// ═══════════════════════════════════════════

function handle_like($db, $method, $cartId) {
    $data = json_decode(file_get_contents('php://input'), true) ?? [];
    $cartId = $cartId ?? $data['cartridge_id'] ?? null;
    if (!$cartId) {
        http_response_code(400);
        echo json_encode(['error' => 'cartridge_id required']);
        return;
    }

    $userId = $data['user_id'] ?? 0;

    if ($method === 'POST') {
        try {
            $db->prepare("
                INSERT INTO likes (cartridge_id, user_id) VALUES (:cart_id, :user_id)
            ")->execute([':cart_id' => $cartId, ':user_id' => $userId]);

            $db->prepare("UPDATE cartridges SET likes = likes + 1 WHERE id = :id")
               ->execute([':id' => $cartId]);

            echo json_encode(['liked' => true]);
        } catch (PDOException $e) {
            echo json_encode(['liked' => false, 'message' => 'Already liked']);
        }
    } elseif ($method === 'DELETE') {
        $db->prepare("DELETE FROM likes WHERE cartridge_id = :cart_id AND user_id = :user_id")
           ->execute([':cart_id' => $cartId, ':user_id' => $userId]);

        $db->prepare("UPDATE cartridges SET likes = MAX(0, likes - 1) WHERE id = :id")
           ->execute([':id' => $cartId]);

        echo json_encode(['liked' => false]);
    }
}

// ═══════════════════════════════════════════
// Upload Handler
// ═══════════════════════════════════════════

function handle_upload($db, $method) {
    if ($method !== 'POST') {
        http_response_code(405);
        echo json_encode(['error' => 'Method not allowed']);
        return;
    }

    if (empty($_FILES['file'])) {
        http_response_code(400);
        echo json_encode(['error' => 'No file uploaded']);
        return;
    }

    $file = $_FILES['file'];
    $type = $_POST['type'] ?? 'sprites';
    $allowedTypes = ['sprites', 'sounds', 'thumbnails'];

    if (!in_array($type, $allowedTypes)) {
        http_response_code(400);
        echo json_encode(['error' => 'Invalid upload type']);
        return;
    }

    $uploadDir = __DIR__ . '/../data/cartridges/' . $type . '/';
    if (!is_dir($uploadDir)) {
        mkdir($uploadDir, 0755, true);
    }

    $ext = pathinfo($file['name'], PATHINFO_EXTENSION);
    $filename = uniqid() . '.' . $ext;
    $dest = $uploadDir . $filename;

    if (move_uploaded_file($file['tmp_name'], $dest)) {
        echo json_encode([
            'success' => true,
            'filename' => $filename,
            'url' => '/data/cartridges/' . $type . '/' . $filename
        ]);
    } else {
        http_response_code(500);
        echo json_encode(['error' => 'Upload failed']);
    }
}

// ═══════════════════════════════════════════
// Helpers
// ═══════════════════════════════════════════

function slugify($text) {
    $text = strtolower(trim($text));
    $text = preg_replace('/[^a-z0-9-]/', '-', $text);
    $text = preg_replace('/-+/', '-', $text);
    return trim($text, '-');
}

function seed_demo_data($db) {
    $demos = [
        ['pixel-jumper', 'Pixel Jumper', 'system', '2d', 'A classic 2D platformer. Watch the layout engine flow.'],
        ['iso-quest', 'Iso Quest', 'system', '25d', 'Explore an isometric world. Practice layout construction.'],
        ['neon-racer', 'Neon Racer', 'system', '1d', 'A minimalist 1D racing game. Gen UI in one dimension.'],
        ['layout-playground', 'Layout Playground', 'system', '2d', 'Practice gen UI with nested row/column/grid layouts.'],
        ['sprite-showcase', 'Sprite Showcase', 'system', '2d', 'Demonstrates the IR → sprite → framebuffer pipeline.'],
        ['counter-demo', 'Counter Demo', 'system', '2d', 'The simplest cartridge. One button, one counter.'],
    ];

    $stmt = $db->prepare("
        INSERT INTO cartridges (slug, title, author, type, description, is_public)
        VALUES (:slug, :title, :author, :type, :description, 1)
    ");

    foreach ($demos as $d) {
        $stmt->execute([
            ':slug' => $d[0],
            ':title' => $d[1],
            ':author' => $d[2],
            ':type' => $d[3],
            ':description' => $d[4]
        ]);
    }
}
