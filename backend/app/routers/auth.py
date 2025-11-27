from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from ..database import get_db
from .. import models, schemas, utils
from datetime import datetime

router = APIRouter(prefix="/api/auth", tags=["Authentication"])


#register
#@router.post("/register")
#def register():

# ------------------------
# LOGIN
# ------------------------
@router.post("/login")
def login(req: schemas.LoginRequest, db: Session = Depends(get_db)):
    user = db.query(models.Users).filter(models.Users.username == req.username).first()

    if not user or not utils.verify_password(req.password, user.password_hash):
        return {
            "success": False,
            "error": {
                "code": "INVALID_CREDENTIALS",
                "message": "Username hoặc password không đúng"
            },
            "meta": {"timestamp": datetime.utcnow(), "version": "v1"}
        }

    token = utils.create_jwt(user)

    return {
        "success": True,
        "data": {
            "user": {
                "id": user.id,
                "username": user.username,
                "role": user.role,
                "email": user.email
            },
            "token": token,
            "expiresIn": 3600
        },
        "meta": {"timestamp": datetime.utcnow(), "version": "v1"}
    }


# ------------------------
# RESET PASSWORD
# ------------------------
@router.post("/reset-password")
def reset_password(req: schemas.ResetPasswordRequest, db: Session = Depends(get_db)):

    if req.newPassword != req.confirmPassword:
        return {
            "success": False,
            "error": {
                "code": "PASSWORD_MISMATCH",
                "message": "New password và confirm password không trùng khớp"
            },
            "meta": {"timestamp": datetime.utcnow(), "version": "v1"}
        }

    user = db.query(models.Users).filter(models.Users.email == req.email).first()

    if not user:
        return {
            "success": False,
            "error": {
                "code": "USER_NOT_FOUND",
                "message": "Email không tồn tại"
            },
            "meta": {"timestamp": datetime.utcnow(), "version": "v1"}
        }

    # Hash new password
    user.password_hash = utils.hash_password(req.newPassword)
    db.commit()

    return {
        "success": True,
        "data": {"message": "Password has been reset successfully"},
        "meta": {"timestamp": datetime.utcnow(), "version": "v1"}
    }
