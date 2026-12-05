import os
from dotenv import load_dotenv
from fastapi import FastAPI, Depends, HTTPException, status, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.exceptions import RequestValidationError
from fastapi.exception_handlers import request_validation_exception_handler
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session
from sqlalchemy import text

import models
from database import engine, get_db
from routers import auth, analysis, public, admin

load_dotenv()

models.Base.metadata.create_all(bind=engine)

app = FastAPI(
    title="VarEscape API Workbench",
    description="Backend API untuk Platform Analisis Variasi Genomik SARS-CoV-2",
    version="1.0.0"
)

@app.exception_handler(RequestValidationError)
async def handle_request_validation(request: Request, exc: RequestValidationError):
    # Validasi apabila salah satu atau kedua berkas FASTQ tidak dikirim.
    if request.method == "POST" and request.url.path.rstrip("/") in {
        "/api/v1/analysis/upload",
        "/api/v1/analysis/validate-headers",
    }:
        missing = {
            error["loc"][-1]
            for error in exc.errors()
            if error.get("loc")
            and error["loc"][0] == "body"
            and error.get("type") in {"missing", "value_error.missing"}
        }

        if missing & {"file_fastq_r1", "file_fastq_r2"}:
            return JSONResponse(
                status_code=422,
                content={
                    "detail": (
                        "Anda harus mengunggah tepat 2 berkas FASTQ "
                        "(Read 1 dan Read 2) dengan format "
                        ".fastq, .fq, .fastq.gz, atau .fq.gz."
                    )
                },
            )

    return await request_validation_exception_handler(request, exc)

raw_origins = os.getenv("ALLOWED_ORIGINS", "http://localhost:3000,http://127.0.0.1:3000,http://localhost:5173,http://127.0.0.1:5173")
origins = [origin.strip() for origin in raw_origins.split(",")]

app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
    expose_headers=["Content-Disposition", "Content-Length"],
)

app.include_router(auth.router)
app.include_router(analysis.router)
app.include_router(public.router)
app.include_router(admin.router)

@app.get("/", tags=["Infrastruktur"])
def root():
    return {"message": "VarEscape API Workbench is running"}

@app.get("/api/v1/health", tags=["Infrastruktur"])
def health_check(db: Session = Depends(get_db)):
    try:
        db.execute(text("SELECT 1"))
        db_status = "connected"
    except Exception:
        # Jangan mengembalikan detail error koneksi/kredensial ke pengunjung API.
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Koneksi database sedang tidak tersedia",
        )

    return {
        "status": "healthy",
        "database": db_status
    }