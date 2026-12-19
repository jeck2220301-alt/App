"""Authentication helpers for the Flask application."""

from __future__ import annotations

import re
from functools import wraps
from typing import Callable, TypeVar, cast

from flask import abort, flash, g, redirect, request, session, url_for
from werkzeug.security import check_password_hash, generate_password_hash

from database import get_db, utc_now

F = TypeVar("F", bound=Callable)
EMAIL_RE = re.compile(r"^[^\s@]+@[^\s@]+\.[^\s@]+$")


def valid_email(value: str) -> bool:
    return len(value) <= 254 and bool(EMAIL_RE.fullmatch(value))


def valid_display_name(value: str) -> bool:
    return 1 <= len(value.strip()) <= 60


def login_required(view: F) -> F:
    @wraps(view)
    def wrapped(*args, **kwargs):
        if g.user is None:
            flash("Inicia sesión para continuar.", "info")
            return redirect(url_for("auth_login", next=request.full_path))
        return view(*args, **kwargs)

    return cast(F, wrapped)


def establish_user_session(user_id: int) -> None:
    session.clear()
    session.permanent = True
    session["user_id"] = user_id
    session["csrf_token"] = __import__("secrets").token_urlsafe(32)


def create_user(email: str, password: str, display_name: str):
    db = get_db()
    cursor = db.execute(
        "INSERT INTO users (email, password_hash, display_name, created_at) VALUES (?, ?, ?, ?)",
        (
            email.strip().lower(),
            generate_password_hash(password, method="pbkdf2:sha256:600000"),
            display_name.strip(),
            utc_now(),
        ),
    )
    db.commit()
    return cursor.lastrowid


def authenticate(email: str, password: str):
    user = get_db().execute(
        "SELECT * FROM users WHERE email = ? COLLATE NOCASE", (email.strip(),)
    ).fetchone()
    if user is None or not check_password_hash(user["password_hash"], password):
        return None
    return user


def require_owner_or_404(row) -> None:
    if row is None:
        abort(404)

