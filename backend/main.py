
import os
import re

from datetime import datetime
from uuid import uuid4
from typing import Optional

from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, Depends, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from pwdlib import PasswordHash

from slowapi import Limiter, _rate_limit_exceeded_handler
from slowapi.errors import RateLimitExceeded
from slowapi.util import get_remote_address

load_dotenv()

from admin_auth import create_admin_token, get_current_admin
from student_auth import create_student_token, get_current_student

from rag.rag_pipeline import ask_policy_question
from rag.vector_store import collection, index_policy_documents

from agents.resolution_agent import resolve_grievance
from agents.classifier import classify_grievance

from models.grievance import GrievanceRequest, GrievanceResponse
from models.user import (
    UserRegister,
    UserResponse,
    UserLogin,
    LoginResponse,
)

from database.mongodb import (
    grievances_collection,
    users_collection,
)


# --------------------------------------------------
# FastAPI Application
# --------------------------------------------------

app = FastAPI(
    title="Student Grievance AI API",
    description=(
        "Backend API for the Agentic AI "
        "Student Grievance Resolution System"
    ),
    version="1.2.0",
)


# --------------------------------------------------
# API Rate Limiting Configuration
# --------------------------------------------------

limiter = Limiter(
    key_func=get_remote_address,
    storage_uri="memory://",
)

app.state.limiter = limiter

app.add_exception_handler(
    RateLimitExceeded,
    _rate_limit_exceeded_handler,
)


# --------------------------------------------------
# CORS Configuration
# --------------------------------------------------

allowed_origins = [
    origin.strip()
    for origin in os.getenv("CORS_ORIGINS", "").split(",")
    if origin.strip()
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=allowed_origins,
    allow_origin_regex=r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$",
    allow_credentials=False,
    allow_methods=["GET", "POST", "PATCH", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type", "Accept"],
)


# --------------------------------------------------
# Policy Document Initialization
# --------------------------------------------------

@app.on_event("startup")
def initialize_policy_documents():
    try:
        chunk_count = collection.count()

        if chunk_count == 0:
            print("Policy collection is empty. Indexing policy PDFs...")

            indexed_count = index_policy_documents()

            print(
                f"Policy indexing completed: "
                f"{indexed_count} chunks processed."
            )
        else:
            print(
                f"Policy collection already contains "
                f"{chunk_count} chunks. Skipping indexing."
            )

    except Exception as exc:
        print(f"WARNING: Policy document initialization failed: {exc}")
        raise


# --------------------------------------------------
# Password Hashing
# --------------------------------------------------

password_hash = PasswordHash.recommended()


# --------------------------------------------------
# Request Models
# --------------------------------------------------

class ResolutionRequest(BaseModel):
    title: str = Field(min_length=1, max_length=200)
    description: str = Field(min_length=1, max_length=5000)
    category: str = ""
    priority: str = ""
    department: str = ""
    academic_level: str = ""


class PolicyQuestionRequest(BaseModel):
    question: str = Field(
        min_length=3,
        max_length=2000,
        description="Student question about university policies",
    )


class ResolveExistingGrievanceRequest(BaseModel):
    grievance_id: str = Field(min_length=1, max_length=100)
    academic_level: str = ""


class AdminStatusUpdate(BaseModel):
    status: str = Field(min_length=1, max_length=30)


ADMIN_STATUSES = [
    "Submitted",
    "In Progress",
    "Resolved",
    "Rejected",
]


# --------------------------------------------------
# Root Endpoint
# --------------------------------------------------

@app.get("/")
def root():
    return {
        "message": "Student Grievance AI Backend is running",
        "status": "success",
    }


# --------------------------------------------------
# Health Check
# --------------------------------------------------

@app.get("/api/health")
def health_check():
    return {
        "status": "healthy",
        "service": "Student Grievance AI API",
    }


# --------------------------------------------------
# Generate Recommendation from Submitted Details
# Student Authentication Required
# --------------------------------------------------

@app.post("/api/grievances/resolve")
@limiter.limit("5/minute")
def resolve_grievance_endpoint(
    request: Request,
    payload: ResolutionRequest,
    current_student: dict = Depends(get_current_student),
):
    try:
        result = resolve_grievance(
            title=payload.title.strip(),
            description=payload.description.strip(),
            category=payload.category,
            priority=payload.priority,
            department=payload.department,
            academic_level=payload.academic_level,
        )

        return result

    except ValueError as exc:
        raise HTTPException(
            status_code=400,
            detail=str(exc),
        ) from exc

    except Exception as exc:
        print("Resolution agent failed:", repr(exc))

        raise HTTPException(
            status_code=500,
            detail="Unable to generate a grievance recommendation.",
        ) from exc


# --------------------------------------------------
# Ask University Policy Question (RAG)
# Student Authentication Required
# --------------------------------------------------

@app.post("/api/policy/ask")
@limiter.limit("10/minute")
def ask_policy(
    request: Request,
    policy_data: PolicyQuestionRequest,
    current_student: dict = Depends(get_current_student),
):
    print("\n==============================")
    print("POLICY QUESTION RECEIVED")
    print("==============================")

    try:
        result = ask_policy_question(
            question=policy_data.question.strip(),
            top_k=5,
        )

        print("Policy question answered successfully.")
        return result

    except Exception as exc:
        print("Policy question processing failed:", repr(exc))

        raise HTTPException(
            status_code=500,
            detail=(
                "Unable to process the policy question. "
                "Please try again later."
            ),
        ) from exc


# --------------------------------------------------
# Register Student
# --------------------------------------------------

@app.post("/api/auth/register", response_model=UserResponse)
@limiter.limit("3/hour")
def register_user(request: Request, user: UserRegister):

    email = user.email.strip().lower()
    student_id = user.student_id.strip()

    existing_email = users_collection.find_one({
        "email": email
    })

    if existing_email:
        raise HTTPException(
            status_code=400,
            detail="Email already registered",
        )

    existing_student = users_collection.find_one({
        "student_id": student_id
    })

    if existing_student:
        raise HTTPException(
            status_code=400,
            detail="Student ID already registered",
        )

    user_id = f"USR-{uuid4().hex[:8].upper()}"

    hashed_password = password_hash.hash(user.password)

    user_data = {
        "user_id": user_id,
        "full_name": user.full_name.strip(),
        "email": email,
        "student_id": student_id,
        "password_hash": hashed_password,
        "role": "student",
        "created_at": datetime.now(),
    }

    users_collection.insert_one(user_data)

    return UserResponse(
        user_id=user_id,
        full_name=user_data["full_name"],
        email=email,
        student_id=student_id,
        role="student",
    )


# --------------------------------------------------
# Student Login
# --------------------------------------------------

@app.post("/api/auth/login", response_model=LoginResponse)
@limiter.limit("10/minute")
def login_user(request: Request, user: UserLogin):

    email = user.email.strip().lower()

    existing_user = users_collection.find_one({
        "email": email
    })

    if not existing_user:
        raise HTTPException(
            status_code=401,
            detail="Invalid email or password",
        )

    if not password_hash.verify(
        user.password,
        existing_user["password_hash"],
    ):
        raise HTTPException(
            status_code=401,
            detail="Invalid email or password",
        )

    if existing_user.get("role") != "student":
        raise HTTPException(
            status_code=403,
            detail="Student access required.",
        )

    access_token = create_student_token(existing_user)

    return LoginResponse(
        user_id=existing_user["user_id"],
        full_name=existing_user["full_name"],
        email=existing_user["email"],
        student_id=existing_user["student_id"],
        role=existing_user["role"],
        access_token=access_token,
    )


# --------------------------------------------------
# Admin Login
# --------------------------------------------------

@app.post("/api/admin/login")
@limiter.limit("5/minute")
def admin_login(request: Request, user: UserLogin):

    email = user.email.strip().lower()

    existing_user = users_collection.find_one({
        "email": email
    })

    if not existing_user:
        raise HTTPException(
            status_code=401,
            detail="Invalid email or password.",
        )

    if not password_hash.verify(
        user.password,
        existing_user["password_hash"],
    ):
        raise HTTPException(
            status_code=401,
            detail="Invalid email or password.",
        )

    if existing_user.get("role") != "admin":
        raise HTTPException(
            status_code=403,
            detail="Administrator access required.",
        )

    token = create_admin_token(existing_user)

    return {
        "message": "Admin login successful.",
        "access_token": token,
        "token_type": "bearer",
        "user": {
            "user_id": existing_user["user_id"],
            "full_name": existing_user["full_name"],
            "email": existing_user["email"],
            "role": "admin",
        },
    }


# --------------------------------------------------
# Create Grievance with AI Classification
# Student Authentication Required
# --------------------------------------------------

@app.post(
    "/api/grievances",
    response_model=GrievanceResponse,
)
@limiter.limit("5/minute")
def create_grievance(
    request: Request,
    grievance: GrievanceRequest,
    current_student: dict = Depends(get_current_student),
):

    student_id = current_student["student_id"]

    print("\n==============================")
    print("AI CLASSIFICATION STARTED")
    print("==============================")

    ai_result = classify_grievance(
        title=grievance.title,
        description=grievance.description,
    )

    print("AI Result:", ai_result)

    ai_category = ai_result.get(
        "category",
        grievance.category,
    )

    ai_priority = ai_result.get(
        "priority",
        grievance.priority,
    )

    ai_department = ai_result.get(
        "department",
        "Not assigned",
    )

    ai_reason = ai_result.get(
        "reason",
        "",
    )

    grievance_id = (
        f"GRV-{datetime.now().year}-"
        f"{uuid4().hex[:6].upper()}"
    )

    grievance_data = {
        "grievance_id": grievance_id,
        "student_id": student_id,
        "title": grievance.title,
        "category": ai_category,
        "description": grievance.description,
        "priority": ai_priority,
        "status": "Submitted",
        "department": ai_department,
        "ai_reason": ai_reason,
        "ai_classified": True,
        "created_at": datetime.now(),
    }

    grievances_collection.insert_one(grievance_data)

    return GrievanceResponse(
        grievance_id=grievance_id,
        student_id=student_id,
        title=grievance.title,
        category=ai_category,
        description=grievance.description,
        priority=ai_priority,
        status="Submitted",
        department=ai_department,
    )


# --------------------------------------------------
# Resolve and Save Existing Grievance (Admin Only)
# --------------------------------------------------

@app.post("/api/grievances/resolve-existing")
@limiter.limit("5/minute")
def resolve_existing_grievance(
    request: Request,
    payload: ResolveExistingGrievanceRequest,
    admin: dict = Depends(get_current_admin),
):

    grievance_id = payload.grievance_id.strip()

    grievance = grievances_collection.find_one(
        {"grievance_id": grievance_id},
        {"_id": 0},
    )

    if not grievance:
        raise HTTPException(
            status_code=404,
            detail="Grievance not found.",
        )

    try:
        result = resolve_grievance(
            title=grievance["title"],
            description=grievance["description"],
            category=grievance.get("category", ""),
            priority=grievance.get("priority", ""),
            department=grievance.get("department", ""),
            academic_level=payload.academic_level.strip().upper(),
        )

        update_result = grievances_collection.update_one(
            {"grievance_id": grievance_id},
            {
                "$set": {
                    "resolution_recommendation": result["recommendation"],
                    "resolution_sources": result["sources"],
                    "resolution_academic_level": result["academic_level"],
                    "resolution_status": result["status"],
                    "resolution_updated_at": datetime.now(),
                    "resolution_generated_by": admin["user_id"],
                }
            },
        )

        if update_result.matched_count == 0:
            raise HTTPException(
                status_code=404,
                detail="Grievance not found while saving recommendation.",
            )

        return {
            "grievance_id": grievance_id,
            "message": "Recommendation generated and saved.",
            **result,
        }

    except HTTPException:
        raise

    except ValueError as exc:
        raise HTTPException(
            status_code=400,
            detail=str(exc),
        ) from exc

    except Exception as exc:
        print("Existing grievance resolution failed:", repr(exc))

        raise HTTPException(
            status_code=500,
            detail="Unable to resolve the grievance.",
        ) from exc


# --------------------------------------------------
# Get Student Grievances
# --------------------------------------------------

@app.get("/api/grievances/me")
def get_student_grievances(
    current_student: dict = Depends(get_current_student),
):
    student_id = current_student["student_id"]

    grievances = list(
        grievances_collection.find(
            {"student_id": student_id},
            {"_id": 0},
        ).sort("created_at", -1)
    )

    return {
        "student_id": student_id,
        "count": len(grievances),
        "grievances": grievances,
    }


# --------------------------------------------------
# Admin Dashboard Statistics
# --------------------------------------------------

@app.get("/api/admin/dashboard")
def admin_dashboard(
    admin: dict = Depends(get_current_admin),
):

    total = grievances_collection.count_documents({})

    submitted = grievances_collection.count_documents({
        "status": "Submitted"
    })

    in_progress = grievances_collection.count_documents({
        "status": "In Progress"
    })

    resolved = grievances_collection.count_documents({
        "status": "Resolved"
    })

    rejected = grievances_collection.count_documents({
        "status": "Rejected"
    })

    return {
        "total_grievances": total,
        "submitted": submitted,
        "in_progress": in_progress,
        "resolved": resolved,
        "rejected": rejected,
        "admin": admin["full_name"],
    }


# --------------------------------------------------
# Admin View and Filter Grievances
# --------------------------------------------------

@app.get("/api/admin/grievances")
def admin_get_grievances(
    status: Optional[str] = None,
    category: Optional[str] = None,
    admin: dict = Depends(get_current_admin),
):

    filters = {}

    if status:
        if status not in ADMIN_STATUSES:
            raise HTTPException(
                status_code=400,
                detail="Invalid grievance status.",
            )

        filters["status"] = status

    if category:
        filters["category"] = {
            "$regex": f"^{re.escape(category)}$",
            "$options": "i",
        }

    grievances = list(
        grievances_collection.find(
            filters,
            {"_id": 0},
        ).sort("created_at", -1)
    )

    return {
        "count": len(grievances),
        "grievances": grievances,
    }


# --------------------------------------------------
# Admin Update Grievance Status
# --------------------------------------------------

@app.patch("/api/admin/grievances/{grievance_id}/status")
def admin_update_grievance_status(
    grievance_id: str,
    request: AdminStatusUpdate,
    admin: dict = Depends(get_current_admin),
):

    new_status = request.status.strip()

    if new_status not in ADMIN_STATUSES:
        raise HTTPException(
            status_code=400,
            detail=f"Status must be one of: {', '.join(ADMIN_STATUSES)}",
        )

    result = grievances_collection.update_one(
        {"grievance_id": grievance_id},
        {
            "$set": {
                "status": new_status,
                "admin_updated_by": admin["user_id"],
                "admin_updated_at": datetime.now(),
            }
        },
    )

    if result.matched_count == 0:
        raise HTTPException(
            status_code=404,
            detail="Grievance not found.",
        )

    return {
        "message": "Grievance status updated successfully.",
        "grievance_id": grievance_id,
        "status": new_status,
    }
