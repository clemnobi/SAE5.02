import os
import sqlite3
from flask import Flask, request, jsonify

app = Flask(__name__)

DB_PATH = os.environ.get("DB_PATH", "/data/app.db")


def get_db():
    os.makedirs(os.path.dirname(DB_PATH), exist_ok=True)
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def init_db():
    with get_db() as conn:
        conn.execute("""
            CREATE TABLE IF NOT EXISTS items (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                description TEXT,
                created_at DATETIME DEFAULT CURRENT_TIMESTAMP
            )
        """)


@app.route("/", methods=["GET"])
def home():
    return jsonify({
        "application": "SAE 5.02 - Backup Platform",
        "status": "running"
    })


@app.route("/health", methods=["GET"])
def health():
    try:
        with get_db() as conn:
            conn.execute("SELECT 1")
        return jsonify({"status": "healthy", "database": "connected"}), 200
    except sqlite3.Error as error:
        return jsonify({"status": "error", "message": str(error)}), 500


@app.route("/items", methods=["GET"])
def get_items():
    with get_db() as conn:
        rows = conn.execute(
            "SELECT * FROM items ORDER BY id"
        ).fetchall()

    return jsonify([dict(row) for row in rows])


@app.route("/items", methods=["POST"])
def add_item():
    data = request.get_json(silent=True) or {}

    name = data.get("name")
    description = data.get("description", "")

    if not name:
        return jsonify({"error": "Le champ name est obligatoire"}), 400

    with get_db() as conn:
        cursor = conn.execute(
            "INSERT INTO items (name, description) VALUES (?, ?)",
            (name, description)
        )
        item_id = cursor.lastrowid

    return jsonify({
        "message": "Donnée ajoutée",
        "id": item_id
    }), 201


if __name__ == "__main__":
    init_db()
    app.run(host="0.0.0.0", port=5000)
