import os
from pathlib import Path

from dotenv import load_dotenv
from sqlalchemy import create_engine
from sqlalchemy.orm import declarative_base, sessionmaker

BASE_DIR = Path(__file__).resolve().parent
load_dotenv(BASE_DIR / ".env")

MIN_SECRET_KEY_LENGTH = 32

SECRET_KEY = os.getenv("SECRET_KEY", "").strip()
if len(SECRET_KEY) < MIN_SECRET_KEY_LENGTH:
    raise RuntimeError(
        f"SECRET_KEY must be set to a random value of at least {MIN_SECRET_KEY_LENGTH} characters. "
        "Copy .env.example to .env and generate one with: "
        'python -c "import secrets; print(secrets.token_hex(32))"'
    )

DATA_DIR = Path(os.getenv("DATA_DIR") or BASE_DIR / "data")
PROFILE_PICTURES_DIR = DATA_DIR / "profile_pictures"
PROFILE_PICTURES_DIR.mkdir(parents=True, exist_ok=True)

DATABASE_URL = os.getenv("DATABASE_URL") or f"sqlite:///{(DATA_DIR / 'aifred.db').as_posix()}"
MODEL_PATH = Path(os.getenv("MODEL_PATH") or BASE_DIR / "body_model.pth")

OLLAMA_URL = (os.getenv("OLLAMA_URL") or "http://localhost:11434").rstrip("/")
OLLAMA_MODEL = os.getenv("OLLAMA_MODEL") or "aifred:latest"

CORS_ORIGINS = [
    origin.strip()
    for origin in (os.getenv("CORS_ORIGINS") or "http://localhost:3000,http://127.0.0.1:3000").split(",")
    if origin.strip()
]

engine = create_engine(DATABASE_URL)
SessionLocal = sessionmaker(bind=engine)
Base = declarative_base()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
