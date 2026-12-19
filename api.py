"""JSON endpoints shared by the Ritmo native client."""

from functools import wraps
import secrets
import sqlite3

from flask import Blueprint, g, jsonify, request, session

from auth import valid_display_name
from database import (
    all_songs, favorite_songs, get_db, playlist_for_user, playlists_for,
    song_by_id, songs_in_playlist, utc_now,
)

api = Blueprint("api", __name__, url_prefix="/api/v1")


def failure(code: str, message: str, status: int):
    return jsonify(error={"code": code, "message": message}), status


def account_required(view):
    @wraps(view)
    def wrapped(*args, **kwargs):
        if not g.user:
            return failure("session_required", "Inicia sesión para continuar.", 401)
        return view(*args, **kwargs)
    return wrapped


def body() -> dict:
    value = request.get_json(silent=True)
    return value if isinstance(value, dict) else {}


def rows(values):
    return [dict(value) for value in values]


@api.get("/session")
def current_session():
    csrf = session.setdefault("csrf_token", secrets.token_urlsafe(32))
    return jsonify(user=dict(g.user) if g.user else None, csrf=csrf)


@api.get("/songs")
def songs():
    return jsonify(songs=rows(all_songs(request.args.get("q", "")[:100])))


@api.get("/library")
@account_required
def library():
    return jsonify(favorites=rows(favorite_songs(g.user["id"])), playlists=rows(playlists_for(g.user["id"])))


@api.post("/favorites/<song_id>")
@account_required
def favorite(song_id):
    if not song_by_id(song_id):
        return failure("not_found", "Canción no disponible.", 404)
    saved = body().get("saved")
    if not isinstance(saved, bool):
        return failure("invalid", "Indica si deseas guardar el favorito.", 400)
    db = get_db()
    if saved:
        db.execute("INSERT OR IGNORE INTO favorites (user_id, song_id, created_at) VALUES (?, ?, ?)",
                   (g.user["id"], song_id, utc_now()))
    else:
        db.execute("DELETE FROM favorites WHERE user_id = ? AND song_id = ?", (g.user["id"], song_id))
    db.commit()
    return jsonify(saved=saved)


@api.post("/playlists")
@account_required
def create_playlist():
    name = body().get("name", "")
    if not isinstance(name, str) or not valid_display_name(name):
        return failure("invalid", "El nombre debe tener entre 1 y 60 caracteres.", 400)
    db = get_db()
    now = utc_now()
    try:
        cursor = db.execute("INSERT INTO playlists (user_id, name, created_at, updated_at) VALUES (?, ?, ?, ?)",
                            (g.user["id"], name.strip(), now, now))
        db.commit()
    except sqlite3.IntegrityError:
        db.rollback()
        return failure("conflict", "Ya tienes una playlist con ese nombre.", 409)
    return jsonify(id=cursor.lastrowid, name=name.strip()), 201


@api.get("/playlists/<int:playlist_id>")
@account_required
def playlist(playlist_id):
    item = playlist_for_user(playlist_id, g.user["id"])
    if not item:
        return failure("not_found", "Playlist no encontrada.", 404)
    return jsonify(playlist=dict(item), songs=rows(songs_in_playlist(playlist_id)))


@api.post("/playlists/<int:playlist_id>/rename")
@account_required
def rename_playlist(playlist_id):
    if not playlist_for_user(playlist_id, g.user["id"]):
        return failure("not_found", "Playlist no encontrada.", 404)
    name = body().get("name", "")
    if not isinstance(name, str) or not valid_display_name(name):
        return failure("invalid", "El nombre debe tener entre 1 y 60 caracteres.", 400)
    db = get_db()
    try:
        db.execute("UPDATE playlists SET name = ?, updated_at = ? WHERE id = ? AND user_id = ?",
                   (name.strip(), utc_now(), playlist_id, g.user["id"]))
        db.commit()
    except sqlite3.IntegrityError:
        db.rollback()
        return failure("conflict", "Ya tienes una playlist con ese nombre.", 409)
    return jsonify(ok=True)


@api.post("/playlists/<int:playlist_id>/delete")
@account_required
def delete_playlist(playlist_id):
    if not playlist_for_user(playlist_id, g.user["id"]):
        return failure("not_found", "Playlist no encontrada.", 404)
    db = get_db()
    db.execute("DELETE FROM playlists WHERE id = ? AND user_id = ?", (playlist_id, g.user["id"]))
    db.commit()
    return jsonify(ok=True)


@api.post("/playlists/<int:playlist_id>/songs/<song_id>")
@account_required
def playlist_song(playlist_id, song_id):
    if not playlist_for_user(playlist_id, g.user["id"]) or not song_by_id(song_id):
        return failure("not_found", "Playlist o canción no encontrada.", 404)
    saved = body().get("saved")
    if not isinstance(saved, bool):
        return failure("invalid", "Indica si deseas añadir la canción.", 400)
    db = get_db()
    if saved:
        position = db.execute("SELECT COALESCE(MAX(position), -1) + 1 FROM playlist_songs WHERE playlist_id = ?",
                              (playlist_id,)).fetchone()[0]
        db.execute("INSERT OR IGNORE INTO playlist_songs (playlist_id, song_id, position, added_at) VALUES (?, ?, ?, ?)",
                   (playlist_id, song_id, position, utc_now()))
    else:
        db.execute("DELETE FROM playlist_songs WHERE playlist_id = ? AND song_id = ?", (playlist_id, song_id))
    db.execute("UPDATE playlists SET updated_at = ? WHERE id = ?", (utc_now(), playlist_id))
    db.commit()
    return jsonify(saved=saved)


@api.post("/me")
@account_required
def update_profile():
    name = body().get("display_name", "")
    if not isinstance(name, str) or not valid_display_name(name):
        return failure("invalid", "El nombre debe tener entre 1 y 60 caracteres.", 400)
    db = get_db()
    db.execute("UPDATE users SET display_name = ? WHERE id = ?", (name.strip(), g.user["id"]))
    db.commit()
    return jsonify(user={"id": g.user["id"], "email": g.user["email"], "display_name": name.strip()})
