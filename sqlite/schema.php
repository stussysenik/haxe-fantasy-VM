<?php
/**
 * Fantasy VM — Database Schema & Initialization
 * SQLite via PDO. Auto-creates tables and seeds demo data.
 */

function fantasyvm_init_db(string $dbPath): PDO {
    // Ensure directory exists
    $dir = dirname($dbPath);
    if (!is_dir($dir)) {
        mkdir($dir, 0755, true);
    }

    $db = new PDO('sqlite:' . $dbPath);
    $db->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
    $db->setAttribute(PDO::ATTR_DEFAULT_FETCH_MODE, PDO::FETCH_ASSOC);

    // Create tables
    $db->exec("
        CREATE TABLE IF NOT EXISTS cartridges (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            slug TEXT UNIQUE NOT NULL,
            title TEXT NOT NULL,
            author TEXT DEFAULT 'Anonymous',
            type TEXT DEFAULT '2d',
            description TEXT DEFAULT '',
            code TEXT DEFAULT '',
            ir_json TEXT DEFAULT '',
            bytecode BLOB DEFAULT NULL,
            sprites TEXT DEFAULT '[]',
            maps TEXT DEFAULT '[]',
            sounds TEXT DEFAULT '[]',
            thumbnail TEXT DEFAULT NULL,
            plays INTEGER DEFAULT 0,
            likes INTEGER DEFAULT 0,
            is_public INTEGER DEFAULT 0,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )
    ");

    $db->exec("
        CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT UNIQUE NOT NULL,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )
    ");

    $db->exec("
        CREATE TABLE IF NOT EXISTS comments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            cartridge_id INTEGER NOT NULL,
            user_id INTEGER DEFAULT 0,
            body TEXT NOT NULL,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (cartridge_id) REFERENCES cartridges(id) ON DELETE CASCADE
        )
    ");

    $db->exec("
        CREATE TABLE IF NOT EXISTS likes (
            cartridge_id INTEGER NOT NULL,
            user_id INTEGER NOT NULL,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (cartridge_id, user_id),
            FOREIGN KEY (cartridge_id) REFERENCES cartridges(id) ON DELETE CASCADE
        )
    ");

    // Create indexes
    $db->exec("CREATE INDEX IF NOT EXISTS idx_cartridges_public ON cartridges(is_public, created_at)");
    $db->exec("CREATE INDEX IF NOT EXISTS idx_cartridges_plays ON cartridges(plays)");
    $db->exec("CREATE INDEX IF NOT EXISTS idx_comments_cartridge ON comments(cartridge_id)");

    return $db;
}
