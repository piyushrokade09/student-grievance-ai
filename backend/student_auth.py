import os
from datetime import datetime, timedelta, timezone

import jwt
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from database.mongodb import users_collection


# --------------------------------------------------
# Student JWT Configuration
# --------------------------------------------------

JWT_SECRET = os.getenv("STUDENT_JWT_SECRET")

if not JWT_SECRET:
    raise RuntimeError(
        "STUDENT_JWT_SECRET is missing from environment variables."
    )

JWT_ALGORITHM = "HS256"
JWT_EXPIRY_HOURS = 8

bearer_scheme = HTTPBearer(auto_error=False)


# --------------------------------------------------
# Generate Student Access Token
# --------------------------------------------------

def create_student_token(user: dict) -> str:

    payload = {
        "user_id": user["user_id"],
        "student_id": user["student_id"],
        "role": "student",
        "exp": datetime.now(timezone.utc)
        + timedelta(hours=JWT_EXPIRY_HOURS),
    }

    return jwt.encode(
        payload,
        JWT_SECRET,
        algorithm=JWT_ALGORITHM,
    )


# --------------------------------------------------
# Verify Student Access Token
# --------------------------------------------------

def get_current_student(
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme),
):

    if credentials is None:
        raise HTTPException(
            status_code=401,
            detail="Student authentication required.",
        )

    token = credentials.credentials

    try:
        payload = jwt.decode(
            token,
            JWT_SECRET,
            algorithms=[JWT_ALGORITHM],
        )

        if payload.get("role") != "student":
            raise HTTPException(
                status_code=403,
                detail="Student access required.",
            )

        student = users_collection.find_one(
            {
                "user_id": payload["user_id"],
                "student_id": payload["student_id"],
                "role": "student",
            },
            {
                "_id": 0,
                "password_hash": 0,
            },
        )

        if not student:
            raise HTTPException(
                status_code=401,
                detail="Student account not found or inactive.",
            )

        return student

    except jwt.InvalidTokenError:
        raise HTTPException(
            status_code=401,
            detail="Invalid or expired student session.",
        )
