from pydantic import BaseModel, EmailStr


class LoginResponse(BaseModel):
    user_id: str
    full_name: str
    email: str
    student_id: str
    role: str
    access_token: str


class UserRegister(BaseModel):
    full_name: str
    email: EmailStr
    student_id: str
    password: str


class UserLogin(BaseModel):
    email: EmailStr
    password: str


class UserResponse(BaseModel):
    user_id: str
    full_name: str
    email: str
    student_id: str
    role: str