
from pydantic import BaseModel
from typing import Optional


class GrievanceRequest(BaseModel):
    title: str
    category: str
    description: str
    priority: str


class GrievanceResponse(BaseModel):
    grievance_id: str
    student_id: str
    title: str
    category: str
    description: str
    priority: str
    status: str
    department: Optional[str] = None

