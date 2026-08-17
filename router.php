<?php
/**
 * Fantasy VM — Front Controller Router
 * For use with PHP built-in server: php -S localhost:8080 router.php
 */
$uri = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$uri = trim($uri, '/');

// API requests go to api/index.php
if (strpos($uri, 'api/') === 0) {
    require __DIR__ . '/api/index.php';
    return;
}

// Serve static files directly
$filePath = __DIR__ . '/' . $uri;
if ($uri && file_exists($filePath) && is_file($filePath)) {
    $ext = pathinfo($filePath, PATHINFO_EXTENSION);
    $mimeTypes = [
        'js' => 'application/javascript',
        'css' => 'text/css',
        'html' => 'text/html',
        'json' => 'application/json',
        'png' => 'image/png',
        'jpg' => 'image/jpeg',
        'gif' => 'image/gif',
        'svg' => 'image/svg+xml',
        'ico' => 'image/x-icon',
        'wav' => 'audio/wav',
        'mp3' => 'audio/mpeg',
    ];
    if (isset($mimeTypes[$ext])) {
        header('Content-Type: ' . $mimeTypes[$ext]);
    }
    readfile($filePath);
    return;
}

// Default to index.html
require __DIR__ . '/www/index.html';
