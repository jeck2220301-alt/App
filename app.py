"""Ritmo: a small mobile-first music web app."""

from __future__ import annotations

import hmac
import os
import secrets
import sqlite3
from datetime import timedelta
from time import monotonic
from pathlib import Path
from urllib.parse import urljoin, urlparse

from flask import (
    Flask,
    abort,
    flash,
    g,
    jsonify,
    redirect,
    render_template,
    request,
    session,
    url_for,
)

from auth import (
    authenticate,
    create_user,
    establish_user_session,
    login_required,
    valid_display_name,
    valid_email,
)
from api import api
from database import (
    all_songs,
    close_db,
    favorite_ids,
    favorite_songs,
    get_db,
    init_db,
    playlist_for_user,
    playlists_for,
    song_by_id,
    songs_in_playlist,
    utc_now,
)

LOGIN_FAILURES: dict[str, list[float]] = {}
LOGIN_WINDOW_SECONDS = 900
LOGIN_MAX_FAILURES = 8


def _load_or_create_local_secret(instance_path: Path) -> str:
    secret_file = instance_path / ".secret_key"
    instance_path.mkdir(parents=True, exist_ok=True)
    if secret_file.exists():
        return secret_file.read_text(encoding="utf-8").strip()
    secret = secrets.token_hex(48)
    secret_file.write_text(secret, encoding="utf-8")
    return secret


def _safe_next_url(target: str | None) -> str:
    if not target:
        return url_for("index")
    base = urlparse(request.host_url)
    candidate = urlparse(urljoin(request.host_url, target))
    if candidate.scheme in {"http", "https"} and candidate.netloc == base.netloc:
        return target
    return url_for("index")


def create_app() -> Flask:
    project_root = Path(__file__).resolve().parent
    instance_root = project_root / "instance"
    app = Flask(
        __name__,
        root_path=str(project_root),
        instance_path=str(instance_root),
        instance_relative_config=True,
    )
    configured_database = Path(os.environ.get("DATABASE_PATH", str(instance_root / "ritmo.sqlite3")))
    if not configured_database.is_absolute():
        configured_database = (project_root / configured_database).resolve()
    app.config.update(
        DATABASE_PATH=str(configured_database),
        SESSION_COOKIE_HTTPONLY=True,
        SESSION_COOKIE_SAMESITE="Lax",
        SESSION_COOKIE_SECURE=os.environ.get("SESSION_COOKIE_SECURE", "0") == "1",
        PERMANENT_SESSION_LIFETIME=timedelta(days=14),
        MAX_CONTENT_LENGTH=128 * 1024,
    )
    if os.environ.get("APP_ENV", "development").lower() == "production":
        secret_key = os.environ.get("SECRET_KEY")
        if not secret_key:
            raise RuntimeError("SECRET_KEY es obligatoria en producción")
        app.config["SECRET_KEY"] = secret_key
        app.config["SESSION_COOKIE_SECURE"] = True
    else:
        app.config["SECRET_KEY"] = os.environ.get("SECRET_KEY") or _load_or_create_local_secret(Path(app.instance_path))

    app.teardown_appcontext(close_db)
    app.register_blueprint(api)
    with app.app_context():
        init_db()

    @app.before_request
    def load_user_and_validate_csrf() -> None:
        g.user = None
        user_id = session.get("user_id")
        if user_id is not None:
            g.user = get_db().execute(
                "SELECT id, email, display_name FROM users WHERE id = ?", (user_id,)
            ).fetchone()
            if g.user is None:
                session.clear()

        if request.method == "POST":
            form_token = request.form.get("csrf_token") or request.headers.get("X-CSRF-Token", "")
            session_token = session.get("csrf_token", "")
            if not form_token or not session_token or not hmac.compare_digest(form_token, session_token):
                abort(400, description="Formulario vencido. Recarga la página e inténtalo otra vez.")

    @app.after_request
    def prevent_private_page_caching(response):
        if response.mimetype == "text/html":
            response.headers["Cache-Control"] = "no-store"
            response.headers["Pragma"] = "no-cache"
        response.headers.setdefault("X-Content-Type-Options", "nosniff")
        response.headers.setdefault("Referrer-Policy", "strict-origin-when-cross-origin")
        response.headers.setdefault("X-Frame-Options", "DENY")
        return response

    @app.context_processor
    def inject_shared_context():
        token = session.setdefault("csrf_token", secrets.token_urlsafe(32))
        user = g.get("user")
        return {
            "csrf_token": token,
            "current_user": user,
            "nav_playlists": playlists_for(user["id"]) if user else [],
            "player_songs": [dict(song) for song in all_songs()],
            "favorite_song_ids": favorite_ids(user["id"]) if user else set(),
        }

    @app.template_filter("duration")
    def format_duration(value: int | None) -> str:
        seconds = max(0, int(value or 0))
        return f"{seconds // 60}:{seconds % 60:02d}"

    @app.route("/", methods=["GET"])
    def index():
        songs = all_songs()
        return render_template("home.html", songs=songs, active_nav="home")

    @app.route("/buscar", methods=["GET"])
    def search():
        query = request.args.get("q", "")[:100].strip()
        songs = all_songs(query)
        if request.headers.get("X-Ritmo-Fragment") == "1":
            return render_template("_search_results.html", songs=songs, query=query)
        return render_template("search.html", songs=songs, query=query, active_nav="explore")

    @app.route("/fuentes", methods=["GET"])
    def licenses():
        return render_template("licenses.html", songs=all_songs(), active_nav="")

    @app.route("/registro", methods=["GET"])
    def register():
        if g.user:
            return redirect(url_for("index"))
        return render_template("auth.html", mode="register", active_nav="")

    @app.route("/registro", methods=["POST"])
    def register_post():
        if g.user:
            return redirect(url_for("index"))
        email = request.form.get("email", "").strip().lower()
        password = request.form.get("password", "")
        password_confirm = request.form.get("password_confirm", "")
        display_name = request.form.get("display_name", "")[:80].strip()
        if not valid_email(email):
            flash("Escribe un correo válido.", "error")
            return render_template("auth.html", mode="register", active_nav=""), 400
        if len(password) < 8 or len(password) > 128:
            flash("La contraseña debe tener entre 8 y 128 caracteres.", "error")
            return render_template("auth.html", mode="register", active_nav=""), 400
        if password != password_confirm:
            flash("Las contraseñas no coinciden.", "error")
            return render_template("auth.html", mode="register", active_nav=""), 400
        if not valid_display_name(display_name):
            flash("El nombre debe tener entre 1 y 60 caracteres.", "error")
            return render_template("auth.html", mode="register", active_nav=""), 400
        try:
            user_id = create_user(email, password, display_name)
        except sqlite3.IntegrityError:
            flash("No se pudo crear la cuenta con esos datos. Revisa el correo o inicia sesión.", "error")
            return render_template("auth.html", mode="register", active_nav=""), 409
        establish_user_session(user_id)
        flash("Tu cuenta ya está lista. ¡Bienvenido a Ritmo!", "success")
        return redirect(url_for("index"))

    @app.route("/iniciar-sesion", methods=["GET"])
    def auth_login():
        if g.user:
            return redirect(url_for("index"))
        return render_template("auth.html", mode="login", active_nav="", next_url=_safe_next_url(request.args.get("next")))

    @app.route("/iniciar-sesion", methods=["POST"])
    def auth_login_post():
        if g.user:
            return redirect(url_for("index"))
        email = request.form.get("email", "")
        password = request.form.get("password", "")
        address = request.remote_addr or "unknown"
        now = monotonic()
        recent = [stamp for stamp in LOGIN_FAILURES.get(address, []) if now - stamp < LOGIN_WINDOW_SECONDS]
        LOGIN_FAILURES[address] = recent
        if len(recent) >= LOGIN_MAX_FAILURES:
            flash("No pudimos iniciar sesión con esos datos. Espera un momento e inténtalo de nuevo.", "error")
            return render_template("auth.html", mode="login", active_nav="", next_url=_safe_next_url(request.form.get("next"))), 429
        user = authenticate(email, password) if len(password) <= 128 else None
        if user is None:
            recent.append(now)
            LOGIN_FAILURES[address] = recent
            flash("No pudimos iniciar sesión con esos datos.", "error")
            return render_template(
                "auth.html", mode="login", active_nav="", next_url=_safe_next_url(request.form.get("next"))
            ), 401
        establish_user_session(user["id"])
        LOGIN_FAILURES.pop(address, None)
        flash(f"Hola, {user['display_name']}.", "success")
        return redirect(_safe_next_url(request.form.get("next")))

    @app.route("/cerrar-sesion", methods=["POST"])
    @login_required
    def logout():
        session.clear()
        flash("Sesión cerrada.", "info")
        return redirect(url_for("index"))

    @app.route("/mi-musica", methods=["GET"])
    @login_required
    def library():
        return render_template(
            "library.html",
            songs=favorite_songs(g.user["id"]),
            playlists=playlists_for(g.user["id"]),
            active_nav="library",
        )

    @app.route("/favoritos/<song_id>/alternar", methods=["POST"])
    def toggle_favorite(song_id: str):
        if not g.user:
            if request.headers.get("X-Ritmo-Async") == "1":
                return jsonify(ok=False, login_url=url_for("auth_login")), 401
            flash("Inicia sesión para guardar favoritos.", "info")
            return redirect(url_for("auth_login", next=request.referrer or url_for("index")))
        song = song_by_id(song_id)
        if song is None:
            abort(404)
        db = get_db()
        existing = db.execute(
            "SELECT 1 FROM favorites WHERE user_id = ? AND song_id = ?",
            (g.user["id"], song_id),
        ).fetchone()
        if existing:
            db.execute("DELETE FROM favorites WHERE user_id = ? AND song_id = ?", (g.user["id"], song_id))
            saved = False
        else:
            db.execute(
                "INSERT OR IGNORE INTO favorites (user_id, song_id, created_at) VALUES (?, ?, ?)",
                (g.user["id"], song_id, utc_now()),
            )
            saved = True
        db.commit()
        if request.headers.get("X-Ritmo-Async") == "1":
            return jsonify(ok=True, saved=saved, song_id=song_id)
        return redirect(request.referrer or url_for("index"))

    @app.route("/playlists", methods=["POST"])
    @login_required
    def create_playlist():
        name = request.form.get("name", "")[:80].strip()
        if not 1 <= len(name) <= 60:
            flash("El nombre de la playlist debe tener entre 1 y 60 caracteres.", "error")
            return redirect(request.referrer or url_for("library"))
        now = utc_now()
        try:
            cursor = get_db().execute(
                "INSERT INTO playlists (user_id, name, created_at, updated_at) VALUES (?, ?, ?, ?)",
                (g.user["id"], name, now, now),
            )
            get_db().commit()
        except sqlite3.IntegrityError:
            flash("Ya tienes una playlist con ese nombre.", "error")
            return redirect(request.referrer or url_for("library"))
        flash("Playlist creada.", "success")
        return redirect(url_for("playlist_detail", playlist_id=cursor.lastrowid))

    @app.route("/playlists/<int:playlist_id>", methods=["GET"])
    @login_required
    def playlist_detail(playlist_id: int):
        playlist = playlist_for_user(playlist_id, g.user["id"])
        if playlist is None:
            abort(404)
        return render_template(
            "playlist.html",
            playlist=playlist,
            songs=songs_in_playlist(playlist_id),
            catalog=all_songs(),
            active_nav="library",
        )

    @app.route("/playlists/<int:playlist_id>/renombrar", methods=["POST"])
    @login_required
    def rename_playlist(playlist_id: int):
        playlist = playlist_for_user(playlist_id, g.user["id"])
        if playlist is None:
            abort(404)
        name = request.form.get("name", "")[:80].strip()
        if not 1 <= len(name) <= 60:
            flash("El nombre debe tener entre 1 y 60 caracteres.", "error")
        else:
            try:
                get_db().execute(
                    "UPDATE playlists SET name = ?, updated_at = ? WHERE id = ? AND user_id = ?",
                    (name, utc_now(), playlist_id, g.user["id"]),
                )
                get_db().commit()
                flash("Nombre actualizado.", "success")
            except sqlite3.IntegrityError:
                flash("Ya tienes una playlist con ese nombre.", "error")
        return redirect(url_for("playlist_detail", playlist_id=playlist_id))

    @app.route("/playlists/<int:playlist_id>/eliminar", methods=["POST"])
    @login_required
    def delete_playlist(playlist_id: int):
        playlist = playlist_for_user(playlist_id, g.user["id"])
        if playlist is None:
            abort(404)
        get_db().execute("DELETE FROM playlists WHERE id = ? AND user_id = ?", (playlist_id, g.user["id"]))
        get_db().commit()
        flash("Playlist eliminada.", "success")
        return redirect(url_for("library"))

    @app.route("/playlists/<int:playlist_id>/canciones/<song_id>/agregar", methods=["POST"])
    @login_required
    def add_playlist_song(playlist_id: int, song_id: str):
        playlist = playlist_for_user(playlist_id, g.user["id"])
        song = song_by_id(song_id)
        if playlist is None:
            abort(404)
        if song is None:
            flash("Esa canción ya no está disponible.", "error")
        else:
            db = get_db()
            pos = db.execute(
                "SELECT COALESCE(MAX(position), -1) + 1 AS next_position FROM playlist_songs WHERE playlist_id = ?",
                (playlist_id,),
            ).fetchone()["next_position"]
            db.execute(
                "INSERT OR IGNORE INTO playlist_songs (playlist_id, song_id, position, added_at) VALUES (?, ?, ?, ?)",
                (playlist_id, song_id, pos, utc_now()),
            )
            db.execute("UPDATE playlists SET updated_at = ? WHERE id = ?", (utc_now(), playlist_id))
            db.commit()
            flash("Canción añadida a la playlist.", "success")
        return redirect(url_for("playlist_detail", playlist_id=playlist_id))

    @app.route("/playlists/<int:playlist_id>/canciones/<song_id>/quitar", methods=["POST"])
    @login_required
    def remove_playlist_song(playlist_id: int, song_id: str):
        playlist = playlist_for_user(playlist_id, g.user["id"])
        if playlist is None:
            abort(404)
        get_db().execute(
            "DELETE FROM playlist_songs WHERE playlist_id = ? AND song_id = ?", (playlist_id, song_id)
        )
        get_db().execute("UPDATE playlists SET updated_at = ? WHERE id = ?", (utc_now(), playlist_id))
        get_db().commit()
        flash("Canción quitada de la playlist.", "success")
        return redirect(url_for("playlist_detail", playlist_id=playlist_id))

    @app.route("/perfil", methods=["GET"])
    @login_required
    def profile():
        return render_template("profile.html", active_nav="profile")

    @app.route("/perfil", methods=["POST"])
    @login_required
    def update_profile():
        name = request.form.get("display_name", "")[:80].strip()
        if not valid_display_name(name):
            flash("El nombre debe tener entre 1 y 60 caracteres.", "error")
        else:
            get_db().execute("UPDATE users SET display_name = ? WHERE id = ?", (name, g.user["id"]))
            get_db().commit()
            flash("Perfil actualizado.", "success")
        return redirect(url_for("profile"))

    @app.route("/manifest.webmanifest", methods=["GET"])
    def manifest():
        return app.send_static_file("manifest.webmanifest")

    @app.route("/sw.js", methods=["GET"])
    def service_worker():
        response = app.send_static_file("sw.js")
        response.headers["Service-Worker-Allowed"] = "/"
        response.headers["Cache-Control"] = "no-cache"
        return response

    @app.route("/healthz", methods=["GET"])
    def healthz():
        return jsonify(status="ok")

    @app.errorhandler(404)
    def not_found(_error):
        return render_template("error.html", code=404, message="No encontramos esa página."), 404

    @app.errorhandler(400)
    def bad_request(error):
        return render_template(
            "error.html", code=400,
            message=getattr(error, "description", "La solicitud no es válida."),
        ), 400

    return app


app = create_app()


if __name__ == "__main__":
    app.run(debug=os.environ.get("FLASK_DEBUG") == "1")
