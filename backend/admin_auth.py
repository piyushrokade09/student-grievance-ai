import os
import base64
import hashlib
import hmac
import json
import secrets
import time
from pathlib import Path

from dotenv import load_dotenv
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from database.mongodb import users_collection

load_dotenv()

# Use hosting environment secret when available.
# Otherwise, use the persistent local secret file.
SECRET_FILE = Path(__file__).parent / ".admin_token_secret"

environment_secret = os.getenv("ADMIN_TOKEN_SECRET")

if environment_secret:
    SECRET = environment_secret.encode("utf-8")
else:
    if not SECRET_FILE.exists():
        SECRET_FILE.write_text(secrets.token_hex(32))
        SECRET_FILE.chmod(0o600)

    SECRET = SECRET_FILE.read_text().strip().encode("utf-8")

bearer_scheme = HTTPBearer(auto_error=False)


def _encode(data: dict) -> str:
    raw = json.dumps(data, separators=(",", ":")).encode()
    return base64.urlsafe_b64encode(raw).decode().rstrip("=")


def create_admin_token(user: dict) -> str:
    payload = {
        "user_id": user["user_id"],
        "exp": int(time.time()) + 60 * 60 * 8,
    }

    body = _encode(payload)
    signature = hmac.new(
        SECRET, body.encode(), hashlib.sha256
    ).hexdigest()

    return f"{body}.{signature}"


def get_current_admin(
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme),
):
    if credentials is None:
        raise HTTPException(
            status_code=401,
            detail="Authentication required.",
        )

    token = credentials.credentials

    try:
        body, supplied_signature = token.split(".", 1)

        expected_signature = hmac.new(
            SECRET, body.encode(), hashlib.sha256
        ).hexdigest()

        if not hmac.compare_digest(
            supplied_signature, expected_signature
        ):
            raise ValueError("Invalid signature")

        padded = body + "=" * (-len(body) % 4)
        payload = json.loads(
            base64.urlsafe_b64decode(padded)
        )

        if payload.get("exp", 0) < int(time.time()):
            raise ValueError("Token expired")

        admin = users_collection.find_one(
            {"user_id": payload["user_id"], "role": "admin"},
            {"_id": 0, "password_hash": 0},
        )

        if not admin:
            raise ValueError("Admin not found")

        return admin

    except Exception:
        raise HTTPException(
            status_code=401,
            detail="Invalid or expired admin session.",
        )