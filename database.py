"""SQLite schema and catalog access for Ritmo."""

from __future__ import annotations

import sqlite3
from datetime import datetime, timezone
from pathlib import Path

from flask import current_app, g


CATALOG = (
    {
        "id": "gymnopedie-no-1",
        "title": "Gymnopédie No. 1",
        "artist": "Erik Satie · Teknopazzo",
        "duration_seconds": 205,
        "genre": "Clásica",
        "audio_url": "https://upload.wikimedia.org/wikipedia/commons/b/b7/Gymnopedie_No._1..ogg",
        "source_url": "https://commons.wikimedia.org/wiki/File:Gymnopedie_No._1..ogg",
        "license": "CC0 1.0",
        "attribution": "Grabación: Teknopazzo. Composición: Erik Satie.",
        "cover_style": "cover-lilac",
    },
    {
        "id": "game-bgm",
        "title": "Game BGM",
        "artist": "Yuyuyunoyuusuke1",
        "duration_seconds": 237,
        "genre": "Ambient",
        "audio_url": "https://upload.wikimedia.org/wikipedia/commons/0/0b/GameBGM.ogg",
        "source_url": "https://commons.wikimedia.org/wiki/File:GameBGM.ogg",
        "license": "CC0 1.0",
        "attribution": "Creación y grabación: Yuyuyunoyuusuke1.",
        "cover_style": "cover-ember",
    },
    {
        "id": "smells-like-rain",
        "title": "Smells Like Rain",
        "artist": "Thecolororangeiscool",
        "duration_seconds": 180,
        "genre": "Indie",
        "audio_url": "https://upload.wikimedia.org/wikipedia/commons/4/43/Smells_Like_Rain.ogg",
        "source_url": "https://commons.wikimedia.org/wiki/File:Smells_Like_Rain.ogg",
        "license": "CC0 1.0",
        "attribution": "Creación y grabación: Thecolororangeiscool.",
        "cover_style": "cover-cyan",
    },
)


SCHEMA = """
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    email TEXT NOT NULL UNIQUE COLLATE NOCASE,
    password_hash TEXT NOT NULL,
    display_name TEXT NOT NULL CHECK(length(display_name) BETWEEN 1 AND 60),
    created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS songs (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    artist TEXT NOT NULL,
    duration_seconds INTEGER NOT NULL CHECK(duration_seconds >= 0),
    genre TEXT NOT NULL,
    audio_url TEXT NOT NULL,
    source_url TEXT NOT NULL,
    license TEXT NOT NULL,
    attribution TEXT,
    cover_style TEXT NOT NULL DEFAULT 'cover-violet',
    published INTEGER NOT NULL DEFAULT 1 CHECK(published IN (0, 1))
);

CREATE TABLE IF NOT EXISTS favorites (
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    song_id TEXT NOT NULL REFERENCES songs(id) ON DELETE CASCADE,
    created_at TEXT NOT NULL,
    PRIMARY KEY(user_id, song_id)
);

CREATE TABLE IF NOT EXISTS playlists (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name TEXT NOT NULL CHECK(length(name) BETWEEN 1 AND 60),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    UNIQUE(user_id, name)
);

CREATE TABLE IF NOT EXISTS playlist_songs (
    playlist_id INTEGER NOT NULL REFERENCES playlists(id) ON DELETE CASCADE,
    song_id TEXT NOT NULL REFERENCES songs(id) ON DELETE CASCADE,
    position INTEGER NOT NULL DEFAULT 0,
    added_at TEXT NOT NULL,
    PRIMARY KEY(playlist_id, song_id)
);

CREATE INDEX IF NOT EXISTS idx_playlists_user ON playlists(user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_playlist_songs_position ON playlist_songs(playlist_id, position);
"""


def utc_now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def connect_db() -> sqlite3.Connection:
    db = sqlite3.connect(current_app.config["DATABASE_PATH"], timeout=10)
    db.row_factory = sqlite3.Row
    db.execute("PRAGMA foreign_keys = ON")
    return db


def get_db() -> sqlite3.Connection:
    if "db" not in g:
        g.db = connect_db()
    return g.db


def close_db(_error: BaseException | None = None) -> None:
    db = g.pop("db", None)
    if db is not None:
        db.close()


def init_db() -> None:
    db_path = Path(current_app.config["DATABASE_PATH"])
    db_path.parent.mkdir(parents=True, exist_ok=True)
    db = connect_db()
    try:
        db.executescript(SCHEMA)
        for song in CATALOG:
            db.execute(
                """INSERT OR IGNORE INTO songs
                   (id, title, artist, duration_seconds, genre, audio_url,
                    source_url, license, attribution, cover_style, published)
                   VALUES (:id, :title, :artist, :duration_seconds, :genre,
                           :audio_url, :source_url, :license, :attribution,
                           :cover_style, 1)""",
                song,
            )
        db.commit()
    finally:
        db.close()


def all_songs(search: str = "") -> list[sqlite3.Row]:
    songs = get_db().execute(
        "SELECT * FROM songs WHERE published = 1 ORDER BY title COLLATE NOCASE, artist COLLATE NOCASE, id"
    ).fetchall()
    needle = search.casefold().strip()
    if not needle:
        return songs
    return [
        song for song in songs
        if needle in song["title"].casefold() or needle in song["artist"].casefold()
    ]


def song_by_id(song_id: str) -> sqlite3.Row | None:
    return get_db().execute(
        "SELECT * FROM songs WHERE id = ? AND published = 1", (song_id,)
    ).fetchone()


def favorite_ids(user_id: int) -> set[str]:
    rows = get_db().execute(
        "SELECT song_id FROM favorites WHERE user_id = ?", (user_id,)
    ).fetchall()
    return {row["song_id"] for row in rows}


def playlists_for(user_id: int) -> list[sqlite3.Row]:
    return get_db().execute(
        """SELECT p.*, COUNT(ps.song_id) AS song_count
           FROM playlists p LEFT JOIN playlist_songs ps ON ps.playlist_id = p.id
           WHERE p.user_id = ? GROUP BY p.id ORDER BY p.updated_at DESC, p.id DESC""",
        (user_id,),
    ).fetchall()


def songs_in_playlist(playlist_id: int) -> list[sqlite3.Row]:
    return get_db().execute(
        """SELECT s.* FROM playlist_songs ps JOIN songs s ON s.id = ps.song_id
           WHERE ps.playlist_id = ? AND s.published = 1
           ORDER BY ps.position, ps.added_at, s.title COLLATE NOCASE""",
        (playlist_id,),
    ).fetchall()


def favorite_songs(user_id: int) -> list[sqlite3.Row]:
    return get_db().execute(
        """SELECT s.* FROM favorites f JOIN songs s ON s.id = f.song_id
           WHERE f.user_id = ? AND s.published = 1
           ORDER BY f.created_at DESC, s.title COLLATE NOCASE""",
        (user_id,),
    ).fetchall()


def playlist_for_user(playlist_id: int, user_id: int) -> sqlite3.Row | None:
    return get_db().execute(
        "SELECT * FROM playlists WHERE id = ? AND user_id = ?", (playlist_id, user_id)
    ).fetchone()
