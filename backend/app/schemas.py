from pydantic import BaseModel, EmailStr
class RegisterIn(BaseModel):
    username: str
    password: str
class LoginRequest(BaseModel):
    username: str
    password: str

class ResetPasswordRequest(BaseModel):
    email: str
    newPassword: str
    confirmPassword: str
    resetToken: str | None = None
