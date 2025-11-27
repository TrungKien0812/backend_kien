from fastapi import FastAPI
from .routers import auth
from .database import Base, engine

# Tạo bảng trong MySQL nếu chưa có
Base.metadata.create_all(bind=engine)

app = FastAPI()

app.include_router(auth.router)

@app.get("/")
def root():
    return {"message": "HCMUT Tutor Backend is running!"}
