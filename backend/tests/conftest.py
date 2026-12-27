import os
import sys
import tempfile
from pathlib import Path

import pytest

BACKEND = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(BACKEND))

# Set before the app is imported: a throwaway key, data folder and database, and no model file
_tmp = tempfile.mkdtemp(prefix="aifred-tests-")
os.environ.update(
    SECRET_KEY="test-only-" + "x" * 32,
    DATA_DIR=_tmp,
    DATABASE_URL=f"sqlite:///{Path(_tmp, 'test.db').as_posix()}",
    MODEL_PATH=str(Path(_tmp, "missing.pth")),
    CORS_ORIGINS="http://localhost:3000",
    OLLAMA_URL="http://127.0.0.1:9",  # nothing listens here; tests never reach a real server
)

from fastapi.testclient import TestClient  # noqa: E402

import main  # noqa: E402
from auth import pwd_context  # noqa: E402
from config import Base, SessionLocal, engine  # noqa: E402

pwd_context.update(bcrypt__rounds=4)  # cheap hashes keep the tests fast


class Account:
    def __init__(self, client, name, gender="Female"):
        self.name = name
        self.credentials = {"email": f"{name}@example.com", "password": f"{name}-password"}
        response = client.post("/add-user", json={
            **self.credentials, "username": name, "firstName": name.title(), "lastName": "Test",
            "birthDate": "1990-01-01", "gender": gender, "height": 170,
        })
        assert response.status_code == 200, response.text
        self.id = response.json()["id"]
        login = client.post("/login", json=self.credentials)
        assert login.status_code == 200, login.text
        self.headers = {"Authorization": f"Bearer {login.json()['access_token']}"}


@pytest.fixture
def client():
    Base.metadata.drop_all(engine)
    Base.metadata.create_all(engine)
    with TestClient(main.app) as test_client:
        yield test_client


@pytest.fixture
def db():
    session = SessionLocal()
    yield session
    session.close()


@pytest.fixture
def alice(client):
    return Account(client, "alice")


@pytest.fixture
def bob(client):
    return Account(client, "bob", gender="Male")


@pytest.fixture
def fake_llm(monkeypatch):
    """Replaces the language model and records what it was asked."""
    calls = []

    def ask(messages):
        calls.append(messages)
        return "Hello from AIfred"

    monkeypatch.setattr(main, "ask_llm", ask)
    return calls
