import io
import os
import subprocess
import sys

import pytest
from PIL import Image

import main
from conftest import BACKEND

CARD_FIELDS = {
    "id", "username", "firstName", "lastName", "profilePicturePath", "role", "streak", "activeToday",
}


def png():
    buffer = io.BytesIO()
    Image.new("RGB", (8, 8), "gray").save(buffer, "PNG")
    return buffer.getvalue()


@pytest.mark.parametrize("key", [None, "", "too-short"])
def test_backend_does_not_start_without_secret_key(key, tmp_path):
    env = {k: v for k, v in os.environ.items() if k != "SECRET_KEY"}
    env["SECRET_KEY"] = key or ""  # an empty value also keeps a developer's own .env from being used
    result = subprocess.run(
        [sys.executable, "-c", "import main"], cwd=BACKEND, env=env, capture_output=True, text=True
    )
    assert result.returncode != 0
    assert "SECRET_KEY must be set" in result.stderr


@pytest.mark.parametrize("field,value", [
    ("role", "admin"), ("status", "banned"), ("password", "x"), ("streak", 999), ("id", 5),
    ("profilePicturePath", "../test.db"),
])
def test_protected_fields_cannot_be_updated(client, alice, field, value):
    before = client.get("/me", headers=alice.headers).json()
    response = client.put(f"/users/{alice.id}", json={field: value, "bio": "new"}, headers=alice.headers)
    assert response.status_code == 422
    assert client.get("/me", headers=alice.headers).json() == before
    assert client.post("/login", json=alice.credentials).status_code == 200


def test_role_is_ignored_at_registration(client):
    response = client.post("/add-user", json={
        "username": "eve", "firstName": "E", "lastName": "E", "birthDate": "1990-01-01",
        "email": "eve@example.com", "gender": "Other", "password": "pw", "role": "admin",
    })
    assert response.json()["role"] == "user"
    assert "password" not in response.json()


def test_own_profile_can_be_updated(client, alice, bob):
    url = f"/users/{alice.id}"
    response = client.put(url, json={"bio": "Hi", "specialHealthConditions": "none"}, headers=alice.headers)
    assert response.status_code == 200 and response.json()["bio"] == "Hi"
    assert client.put(url, json={"username": "bob"}, headers=alice.headers).status_code == 409


def test_lists_only_return_card_fields(client, alice, bob):
    client.put(f"/users/{bob.id}", json={"specialHealthConditions": "secret"}, headers=bob.headers)
    suggested = client.get(f"/users/{alice.id}/suggested-follows", headers=alice.headers).json()
    assert client.post(f"/users/{alice.id}/follow/{bob.id}", headers=alice.headers).status_code == 200
    following = client.get(f"/users/{alice.id}/following", headers=alice.headers).json()
    followers = client.get(f"/users/{bob.id}/followers", headers=bob.headers).json()
    leaderboard = client.get("/leaderboard", headers=alice.headers).json()

    assert [u["id"] for u in suggested] == [u["id"] for u in following] == [bob.id]
    assert [u["id"] for u in followers] == [alice.id]
    assert len(leaderboard) == 2
    for user in suggested + following + followers + leaderboard:
        assert set(user) == CARD_FIELDS
        assert user["activeToday"] is True

    stats = client.get(f"/users/{bob.id}/followers-following-stats", headers=alice.headers).json()
    assert stats == {"following": 0, "followers": 1}


def test_new_user_can_log_metrics_and_see_stats(client, alice):
    stats_url = f"/users/{alice.id}/stats"
    assert client.get(stats_url, headers=alice.headers).json()["bmi"] is None
    # the app sends the value as text
    for value in ("60", "57.8"):
        response = client.post(
            f"/users/{alice.id}/metrics/by-type/weight/logs", json={"value": value}, headers=alice.headers
        )
        assert response.status_code == 200
    stats = client.get(stats_url, headers=alice.headers).json()
    assert stats["weight"] == "57.80" and stats["bmi"] == "20.00"


def test_chat_and_no_health_data_in_output(client, alice, fake_llm, capsys):
    client.put(f"/users/{alice.id}", json={"specialHealthConditions": "asthma"}, headers=alice.headers)
    chat = client.post(f"/chats/{alice.id}", json={"title": "Plan"}, headers=alice.headers).json()
    url = f"/chats/{alice.id}/{chat['id']}"
    for text in ("first question", "second question"):
        assert client.post(url, json={"content": text}, headers=alice.headers).json()["is_ai"] is True

    assert [m["role"] for m in fake_llm[1]] == ["system", "user", "assistant", "user"]
    assert "asthma" in fake_llm[1][0]["content"]
    messages = client.get(url, headers=alice.headers).json()["messages"]
    assert [m["is_ai"] for m in messages] == [False, True, False, True]
    output = capsys.readouterr()
    assert "asthma" not in output.out + output.err and "question" not in output.out + output.err

    assert client.delete(f"{url}/{messages[2]['id']}", headers=alice.headers).status_code == 200
    assert len(client.get(url, headers=alice.headers).json()["messages"]) == 2
    assert client.delete(url, headers=alice.headers).status_code == 200


def test_unavailable_llm_gives_clear_error(client, alice):
    response = client.get(f"/users/{alice.id}/suggestions", headers=alice.headers)
    assert response.status_code == 502


def test_suggestions(client, alice, monkeypatch):
    keys = [f"{kind}_{i}" for kind in ("workout", "nutrition") for i in range(1, 5)]
    answer = "<think>hm</think>```json\n{" + ", ".join(f'"{k}": "{k}!"' for k in keys) + "}\n```"
    monkeypatch.setattr(main, "ask_llm", lambda messages: answer)
    response = client.get(f"/users/{alice.id}/suggestions", headers=alice.headers)
    assert response.json()["nutrition_suggestion_4"] == "nutrition_4!"


def test_photo_analysis_without_model_file(client, alice):
    response = client.post(
        f"/users/{alice.id}/predict-image", files={"file": ("a.png", png())}, headers=alice.headers
    )
    assert response.status_code == 503
    assert "model file is not installed" in response.json()["detail"]


def test_photo_analysis_saves_scores(client, alice, monkeypatch):
    scores = {"muscular": "20.00", "healthy": "50.00", "fat": "30.00"}
    monkeypatch.setattr(main, "predict_image", lambda contents, gender: scores)
    response = client.post(
        f"/users/{alice.id}/predict-image", files={"file": ("a.png", png())}, headers=alice.headers
    )
    assert response.json() == scores
    metrics = client.get(f"/users/{alice.id}/metrics", headers=alice.headers).json()
    assert {m["metric_type"]: m["logs"][0]["value"] for m in metrics} == {
        "vision_health": 50, "vision_fat": 30, "vision_muscle": 20,
    }


def test_profile_picture(client, alice, bob):
    url = f"/users/{alice.id}/profile-picture"
    bad = client.post(url, files={"file": ("a.png", b"not an image")}, headers=alice.headers)
    assert bad.status_code == 400
    response = client.post(url, files={"file": ("../../evil.png", png())}, headers=alice.headers)
    name = response.json()["profilePicturePath"]
    assert "evil" not in name
    assert client.get(f"/profile_pictures/{name}").status_code == 401
    assert client.get(f"/profile_pictures/{name}", headers=bob.headers).content == png()
    for path in ("test.db", "..%2Ftest.db", "..%5Ctest.db"):
        assert client.get(f"/profile_pictures/{path}", headers=bob.headers).status_code == 404


@pytest.mark.parametrize("origin,allowed", [("http://localhost:3000", True), ("https://evil.example", False)])
def test_cors(client, origin, allowed):
    response = client.options("/me", headers={"Origin": origin, "Access-Control-Request-Method": "GET"})
    assert (response.headers.get("access-control-allow-origin") == origin) is allowed
