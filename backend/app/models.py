from sqlalchemy import Column, String, DateTime, Enum, Boolean, ForeignKey, Integer, Text
from sqlalchemy.sql import func
from sqlalchemy.orm import relationship
from .database import Base
import enum

class UserRole(enum.Enum):
    student = "student"
    tutor = "tutor"
    thirdparty = "thirdparty"

class UserStatus(enum.Enum):
    active = "active"
    inactive = "inactive"
    suspended = "suspended"

class Users(Base):
    __tablename__ = "users"

    id = Column(String(36), primary_key=True)
    username = Column(String(50), unique=True)
    password_hash = Column(String(255))
    email = Column(String(100), unique=True)
    role = Column(Enum(UserRole))
    status = Column(Enum(UserStatus))
    created_at = Column(DateTime, default=func.now())
    updated_at = Column(DateTime, default=func.now(), onupdate=func.now())

class PasswordResetTokens(Base):
    __tablename__ = "password_reset_tokens"

    id = Column(String(36), primary_key=True)
    user_id = Column(String(36), ForeignKey("users.id"))
    token = Column(String(255))
    expires_at = Column(DateTime)
    used = Column(Boolean, default=False)
    created_at = Column(DateTime, default=func.now())
