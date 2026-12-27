"""No access without a login, and no access to somebody else's data."""
import re
from datetime import timedelta

import pytest
from fastapi.routing import APIRoute
from jose import jwt

import main
from auth import create_access_token

PUBLIC = {("POST", "/add-user"), ("POST", "/login")}
# Any logged-in user may call these for another user's id
SHARED = {("GET", "/users/{user_id}/followers-following-stats")}

ROUTES = sorted(
    (method, route.path)
    for route in main.app.routes
    if isinstance(route, APIRoute)
    for method in route.methods
)
PROTECTED = [r for r in ROUTES if r not in PUBLIC]
OWNER_ONLY = [r for r in PROTECTED if "{user_id}" in r[1] and r not in SHARED]


def fill(path, user_id=1):
    path = path.replace("{user_id}", str(user_id)).replace("{metric_type}", "weight")
    path = path.replace("{filename}", "a.png")
    return re.sub(r"{\w+}", "1", path)


def test_route_lists_are_not_empty():
    assert len(PROTECTED) > 25 and len(OWNER_ONLY) > 20
    assert PUBLIC <= set(ROUTES) and SHARED <= set(ROUTES)


@pytest.mark.parametrize("method,path", PROTECTED)
def test_requires_login(client, method, path):
    assert client.request(method, fill(path)).status_code == 401


@pytest.mark.parametrize("method,path", OWNER_ONLY)
def test_other_users_data_is_forbidden(client, alice, bob, method, path):
    response = client.request(method, fill(path, alice.id), headers=bob.headers)
    assert response.status_code == 403


@pytest.mark.parametrize("token", [
    "not-a-token",
    jwt.encode({"sub": "1"}, "some-other-key", algorithm="HS256"),
    create_access_token({"sub": "1"}, timedelta(seconds=-1)),
    create_access_token({"sub": "abc"}),
    create_access_token({}),
    create_access_token({"sub": "999"}),
], ids=["garbage", "wrong-key", "expired", "bad-subject", "no-subject", "unknown-user"])
def test_invalid_tokens_are_rejected(client, alice, token):
    assert client.get("/me", headers={"Authorization": f"Bearer {token}"}).status_code == 401


def test_own_id_in_path_does_not_open_other_users_items(client, alice, bob, fake_llm):
    chat = client.post(f"/chats/{alice.id}", json={"title": "Private"}, headers=alice.headers).json()
    log = client.post(
        f"/users/{alice.id}/metrics/by-type/weight/logs", json={"value": 60}, headers=alice.headers
    ).json()
    metric = client.get(f"/users/{alice.id}/metrics", headers=alice.headers).json()[0]

    chat_url = f"/chats/{bob.id}/{chat['id']}"
    metric_url = f"/users/{bob.id}/metrics/{metric['id']}"
    for method, url, body in [
        ("GET", chat_url, None),
        ("POST", chat_url, {"content": "hi"}),
        ("PUT", chat_url, {"title": "x"}),
        ("DELETE", chat_url, None),
        ("DELETE", f"{chat_url}/1", None),
        ("GET", metric_url, None),
        ("PUT", metric_url, {"unit": "x"}),
        ("DELETE", metric_url, None),
        ("GET", f"{metric_url}/logs", None),
        ("POST", f"{metric_url}/logs", {"value": 1}),
        ("GET", f"{metric_url}/logs/{log['id']}", None),
        ("DELETE", f"{metric_url}/logs/{log['id']}", None),
    ]:
        assert client.request(method, url, json=body, headers=bob.headers).status_code == 404, (method, url)
    assert fake_llm == []
    assert client.get(f"/chats/{alice.id}/{chat['id']}", headers=alice.headers).json()["title"] == "Private"


def test_removed_endpoints_stay_removed(client, alice):
    assert client.post("/reset-db", headers=alice.headers).status_code == 404
    assert client.get("/get-all-users", headers=alice.headers).status_code == 404


def test_streak_reset_is_admin_only(client, alice, db):
    from models import User

    assert client.put("/midnight-streak-reset", headers=alice.headers).status_code == 403
    db.get(User, alice.id).role = "admin"
    db.commit()
    assert client.put("/midnight-streak-reset", headers=alice.headers).status_code == 200
