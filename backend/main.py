import json
import random
import re
import uuid
from datetime import date, timedelta

import requests
from fastapi import Body, Depends, FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

from auth import (
    create_access_token,
    get_admin,
    get_current_user,
    get_own_user,
    get_password_hash,
    verify_password,
)
from config import CORS_ORIGINS, OLLAMA_MODEL, OLLAMA_URL, PROFILE_PICTURES_DIR, Base, engine, get_db
from enums import MetricType, Status, metric_emoji_map, metric_min_max_map, metric_unit_map
from models import Chat, Follow, Message, MetricCollection, MetricLog, User
from schemas import (
    ChatCreate,
    ChatRead,
    MessageCreate,
    MessageRead,
    MetricCollectionCreate,
    MetricCollectionRead,
    MetricCollectionUpdate,
    MetricLogCreate,
    MetricLogRead,
    PredictionResponse,
    UserCardResponse,
    UserCreate,
    UserResponse,
    UserSelfUpdate,
    UserStatsResponse,
    UserSuggestionResponse,
)
from vision import GENDER_VALUES, InvalidImage, VisionUnavailable, open_image, predict_image

MAX_UPLOAD_BYTES = 10 * 1024 * 1024
IMAGE_EXTENSIONS = {"JPEG": "jpg", "PNG": "png", "WEBP": "webp"}

Base.metadata.create_all(bind=engine)

app = FastAPI(title="AIfred API")
app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_credentials=False,  # the app sends a bearer token, not cookies
    allow_methods=["GET", "POST", "PUT", "DELETE"],
    allow_headers=["Authorization", "Content-Type"],
)


# ---------------------------------------------------------------- helpers

def to_card(user: User) -> UserCardResponse:
    """The only view of a user that other users may see."""
    return UserCardResponse(
        id=user.id,
        username=user.username,
        firstName=user.firstName or "",
        lastName=user.lastName or "",
        profilePicturePath=user.profilePicturePath,
        role=user.role,
        streak=user.streak or 0,
        activeToday=user.lastLoginDate == date.today(),
    )


def get_metric(db: Session, user: User, metric_id: int) -> MetricCollection:
    metric = db.query(MetricCollection).filter(
        MetricCollection.id == metric_id, MetricCollection.user_id == user.id
    ).first()
    if not metric:
        raise HTTPException(status_code=404, detail="Metric not found")
    return metric


def get_metric_log(db: Session, user: User, metric_id: int, log_id: int) -> MetricLog:
    metric = get_metric(db, user, metric_id)
    log = db.query(MetricLog).filter(
        MetricLog.id == log_id, MetricLog.metric_collection_id == metric.id
    ).first()
    if not log:
        raise HTTPException(status_code=404, detail="Log not found")
    return log


def get_chat(db: Session, user: User, chat_id: int) -> Chat:
    chat = db.query(Chat).filter(Chat.id == chat_id, Chat.user_id == user.id).first()
    if not chat:
        raise HTTPException(status_code=404, detail="Chat not found")
    return chat


def get_or_create_metric(db: Session, user: User, metric_type: MetricType) -> MetricCollection:
    metric = db.query(MetricCollection).filter(
        MetricCollection.user_id == user.id, MetricCollection.metric_type == metric_type.value
    ).first()
    if not metric:
        min_value, max_value = metric_min_max_map[metric_type]
        metric = MetricCollection(
            user_id=user.id,
            unit=metric_unit_map[metric_type],
            metric_type=metric_type.value,
            min_value=min_value,
            max_value=max_value,
            emoji=metric_emoji_map[metric_type],
        )
        db.add(metric)
        db.commit()
        db.refresh(metric)
    return metric


def add_metric_log(db: Session, metric: MetricCollection, log: MetricLogCreate) -> MetricLog:
    db_log = MetricLog(**log.model_dump(exclude_none=True), metric_collection_id=metric.id)
    db.add(db_log)
    db.commit()
    db.refresh(db_log)
    return db_log


def latest_metric_value(db: Session, user: User, metric_type: MetricType) -> float | None:
    log = (
        db.query(MetricLog)
        .join(MetricCollection)
        .filter(MetricCollection.user_id == user.id, MetricCollection.metric_type == metric_type.value)
        .order_by(MetricLog.timestamp.desc())
        .first()
    )
    return log.value if log else None


def read_upload(file: UploadFile) -> bytes:
    contents = file.file.read(MAX_UPLOAD_BYTES + 1)
    if len(contents) > MAX_UPLOAD_BYTES:
        raise HTTPException(status_code=413, detail="The image is larger than 10 MB")
    return contents


def describe_user(db: Session, user: User) -> str:
    """The user's profile and latest metrics, as context for the language model."""
    age = "unknown"
    if user.birthDate:
        age = (date.today() - date.fromisoformat(user.birthDate)).days // 365

    metric_lines = []
    for metric in db.query(MetricCollection).filter(MetricCollection.user_id == user.id).all():
        logs = (
            db.query(MetricLog)
            .filter(MetricLog.metric_collection_id == metric.id)
            .order_by(MetricLog.timestamp.desc())
            .limit(6)
            .all()
        )
        if logs:
            values = ", ".join(f"{log.value} ({log.timestamp.strftime('%d %b')})" for log in logs)
            metric_lines.append(f"{metric.metric_type} ({metric.unit}): {values}")

    return (
        f"Username: {user.username}, Name: {user.firstName} {user.lastName}, "
        f"Age: {age}, Gender: {user.gender}, "
        f"Height: {user.height} Streak: {user.streak}, "
        f"Special Health Conditions: {user.specialHealthConditions}, "
        "Metrics: " + "\n".join(metric_lines) + ", "
    )


def ask_llm(messages: list[dict]) -> str:
    try:
        response = requests.post(
            f"{OLLAMA_URL}/api/chat",
            json={"model": OLLAMA_MODEL, "messages": messages, "stream": False},
            timeout=120,
        )
        response.raise_for_status()
        return response.json()["message"]["content"]
    except (requests.RequestException, ValueError, KeyError):
        raise HTTPException(status_code=502, detail="The language model is not available")


# ---------------------------------------------------------------- register and login (public)

@app.post("/add-user", response_model=UserResponse)
def create_user(user: UserCreate, db: Session = Depends(get_db)):
    existing_user = db.query(User).filter(
        (User.username == user.username) | (User.email == user.email)
    ).first()
    if existing_user:
        raise HTTPException(status_code=409, detail="Username or email already exists")

    db_user = User(**user.model_dump(exclude={"password"}), password=get_password_hash(user.password))
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    return db_user


@app.post("/login")
def login_user(email: str = Body(...), password: str = Body(...), db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == email).first()
    if not user or not verify_password(password, user.password):
        raise HTTPException(status_code=401, detail="Invalid credentials")

    if user.lastLoginDate:
        diff = (date.today() - user.lastLoginDate).days
        if diff == 1:
            user.streak += 1
        elif diff > 1:
            user.streak = 0

    user.lastLoginDate = date.today()
    db.commit()
    db.refresh(user)

    return {
        "access_token": create_access_token(data={"sub": str(user.id)}),
        "token_type": "bearer",
        "user_id": user.id,
        "username": user.username,
    }


# ---------------------------------------------------------------- admin

@app.put("/midnight-streak-reset")
def reset_streaks(_: User = Depends(get_admin), db: Session = Depends(get_db)):
    # reset the streaks of all users who have not logged in today or yesterday
    yesterday = date.today() - timedelta(days=1)
    db.query(User).filter(User.lastLoginDate < yesterday).update({"streak": 0})
    db.commit()
    return {"message": "Streaks reset successfully"}


# ---------------------------------------------------------------- own profile

@app.get("/me", response_model=UserResponse)
def read_current_user(current_user: User = Depends(get_current_user)):
    return current_user


@app.get("/users/{user_id}", response_model=UserResponse)
def get_user(user: User = Depends(get_own_user)):
    return user


@app.put("/users/{user_id}", response_model=UserResponse)
def update_user(updated_data: UserSelfUpdate, user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    changes = updated_data.model_dump(exclude_none=True)

    for field, label in (("username", "Username"), ("email", "Email")):
        if field in changes:
            taken = db.query(User).filter(getattr(User, field) == changes[field], User.id != user.id).first()
            if taken:
                raise HTTPException(status_code=409, detail=f"{label} already exists")

    for field, value in changes.items():
        setattr(user, field, value)

    db.commit()
    db.refresh(user)
    return user


@app.get("/users/{user_id}/stats", response_model=UserStatsResponse)
def get_user_stats(user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    weight = latest_metric_value(db, user, MetricType.weight)
    muscle_mass = latest_metric_value(db, user, MetricType.muscleMass)

    bmi = None
    if weight is not None and user.height and user.height > 0:
        bmi = weight / (user.height / 100) ** 2  # height is in cm

    def text(value):
        return None if value is None else f"{value:.2f}"

    return UserStatsResponse(
        id=user.id,
        username=user.username,
        streak=user.streak or 0,
        bmi=text(bmi),
        weight=text(weight),
        height=text(user.height),
        muscleMass=text(muscle_mass),
    )


@app.post("/users/{user_id}/profile-picture")
def update_profile_picture(
    file: UploadFile = File(...), user: User = Depends(get_own_user), db: Session = Depends(get_db)
):
    contents = read_upload(file)
    try:
        extension = IMAGE_EXTENSIONS.get(open_image(contents).format)
    except InvalidImage as error:
        raise HTTPException(status_code=400, detail=str(error))
    if extension is None:
        raise HTTPException(status_code=400, detail="Use a JPEG, PNG or WebP image")

    # the name is generated, so nothing from the client reaches the file system
    filename = f"{uuid.uuid4().hex}.{extension}"
    (PROFILE_PICTURES_DIR / filename).write_bytes(contents)

    previous = user.profilePicturePath
    user.profilePicturePath = filename
    db.commit()
    if previous:
        (PROFILE_PICTURES_DIR / previous).unlink(missing_ok=True)
    return {"info": "Profile picture updated successfully", "profilePicturePath": filename}


@app.get("/profile_pictures/{filename}")
def get_profile_picture(filename: str, _: User = Depends(get_current_user), db: Session = Depends(get_db)):
    # only serve names that belong to a user, never arbitrary paths
    known = db.query(User.id).filter(User.profilePicturePath == filename).first()
    path = PROFILE_PICTURES_DIR / filename
    if not known or not path.is_file():
        raise HTTPException(status_code=404, detail="Picture not found")
    return FileResponse(path)


# ---------------------------------------------------------------- follows and leaderboard

@app.post("/users/{user_id}/follow/{follow_user_id}")
def follow_user(follow_user_id: int, user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    if user.id == follow_user_id:
        raise HTTPException(status_code=409, detail="Cannot follow yourself")
    if db.get(User, follow_user_id) is None:
        raise HTTPException(status_code=404, detail="User to follow not found")

    existing_follow = db.query(Follow).filter(
        Follow.follower_id == user.id, Follow.followed_id == follow_user_id
    ).first()
    if existing_follow:
        raise HTTPException(status_code=409, detail="Already following this user")

    db.add(Follow(follower_id=user.id, followed_id=follow_user_id))
    db.commit()
    return {"message": "Followed successfully"}


@app.post("/users/{user_id}/unfollow/{unfollow_user_id}")
def unfollow_user(unfollow_user_id: int, user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    existing_follow = db.query(Follow).filter(
        Follow.follower_id == user.id, Follow.followed_id == unfollow_user_id
    ).first()
    if not existing_follow:
        raise HTTPException(status_code=409, detail="Not following this user")

    db.delete(existing_follow)
    db.commit()
    return {"message": "Unfollowed successfully"}


@app.get("/users/{user_id}/following", response_model=list[UserCardResponse])
def get_following_users(user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    followed = db.query(Follow.followed_id).filter(Follow.follower_id == user.id)
    return [to_card(u) for u in db.query(User).filter(User.id.in_(followed)).all()]


@app.get("/users/{user_id}/followers", response_model=list[UserCardResponse])
def get_followers(user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    followers = db.query(Follow.follower_id).filter(Follow.followed_id == user.id)
    return [to_card(u) for u in db.query(User).filter(User.id.in_(followers)).all()]


@app.get("/users/{user_id}/suggested-follows", response_model=list[UserCardResponse])
def get_suggested_follows(user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    followed = db.query(Follow.followed_id).filter(Follow.follower_id == user.id)
    candidates = db.query(User).filter(
        User.id != user.id, User.id.notin_(followed), User.status == Status.active
    ).all()
    return [to_card(u) for u in random.sample(candidates, min(5, len(candidates)))]


# Only two counts, so any logged-in user may see them on another user's page
@app.get("/users/{user_id}/followers-following-stats")
def get_followers_following_stats(
    user_id: int, _: User = Depends(get_current_user), db: Session = Depends(get_db)
):
    if db.get(User, user_id) is None:
        raise HTTPException(status_code=404, detail="User not found")
    return {
        "following": db.query(Follow).filter(Follow.follower_id == user_id).count(),
        "followers": db.query(Follow).filter(Follow.followed_id == user_id).count(),
    }


@app.get("/leaderboard", response_model=list[UserCardResponse])
def get_leaderboard(_: User = Depends(get_current_user), db: Session = Depends(get_db)):
    users = (
        db.query(User)
        .filter(User.status == Status.active)
        .order_by(User.streak.desc().nullslast())
        .limit(10)
        .all()
    )
    return [to_card(u) for u in users]


# ---------------------------------------------------------------- photo analysis

@app.post("/users/{user_id}/predict-image", response_model=PredictionResponse)
def predict_user_image(
    file: UploadFile = File(...), user: User = Depends(get_own_user), db: Session = Depends(get_db)
):
    if user.gender not in GENDER_VALUES:
        raise HTTPException(
            status_code=422,
            detail="Photo analysis only supports the profile genders Male and Female, because of its training data.",
        )
    try:
        result = predict_image(read_upload(file), gender=user.gender)
    except VisionUnavailable as error:
        raise HTTPException(status_code=503, detail=str(error))
    except InvalidImage as error:
        raise HTTPException(status_code=400, detail=str(error))

    for label, metric_type in (
        ("healthy", MetricType.vision_health),
        ("fat", MetricType.vision_fat),
        ("muscular", MetricType.vision_muscle),
    ):
        add_metric_log(db, get_or_create_metric(db, user, metric_type), MetricLogCreate(value=result[label]))

    return PredictionResponse(**result)


# ---------------------------------------------------------------- metrics

@app.get("/users/{user_id}/metrics", response_model=list[MetricCollectionRead])
def get_user_metrics(user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    return db.query(MetricCollection).filter(MetricCollection.user_id == user.id).all()


@app.post("/users/{user_id}/metrics", response_model=MetricCollectionRead)
def create_user_metric(
    metric: MetricCollectionCreate, user: User = Depends(get_own_user), db: Session = Depends(get_db)
):
    existing_metric = db.query(MetricCollection).filter(
        MetricCollection.user_id == user.id, MetricCollection.metric_type == metric.metric_type.value
    ).first()
    if existing_metric:
        raise HTTPException(status_code=409, detail="Metric type already exists for this user")

    db_metric = MetricCollection(**metric.model_dump(mode="json"), user_id=user.id)
    db.add(db_metric)
    db.commit()
    db.refresh(db_metric)
    return db_metric


@app.get("/users/{user_id}/metrics/{metric_id}", response_model=MetricCollectionRead)
def get_user_metric(metric_id: int, user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    return get_metric(db, user, metric_id)


@app.put("/users/{user_id}/metrics/{metric_id}", response_model=MetricCollectionRead)
def update_user_metric(
    metric_id: int,
    updated_data: MetricCollectionUpdate,
    user: User = Depends(get_own_user),
    db: Session = Depends(get_db),
):
    metric = get_metric(db, user, metric_id)
    for field, value in updated_data.model_dump(mode="json", exclude_none=True).items():
        setattr(metric, field, value)
    db.commit()
    db.refresh(metric)
    return metric


@app.delete("/users/{user_id}/metrics/{metric_id}")
def delete_user_metric(metric_id: int, user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    db.delete(get_metric(db, user, metric_id))
    db.commit()
    return {"message": "Metric deleted successfully"}


@app.post("/users/{user_id}/metrics/{metric_id}/logs", response_model=MetricLogRead)
def create_user_metric_log(
    metric_id: int, log: MetricLogCreate, user: User = Depends(get_own_user), db: Session = Depends(get_db)
):
    return add_metric_log(db, get_metric(db, user, metric_id), log)


# same, but by metric type; the metric is created with its first log
@app.post("/users/{user_id}/metrics/by-type/{metric_type}/logs", response_model=MetricLogRead)
def create_user_metric_log_by_type(
    metric_type: MetricType,
    log: MetricLogCreate,
    user: User = Depends(get_own_user),
    db: Session = Depends(get_db),
):
    return add_metric_log(db, get_or_create_metric(db, user, metric_type), log)


@app.get("/users/{user_id}/metrics/{metric_id}/logs", response_model=list[MetricLogRead])
def get_user_metric_logs(metric_id: int, user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    return get_metric(db, user, metric_id).logs


@app.get("/users/{user_id}/metrics/{metric_id}/logs/{log_id}", response_model=MetricLogRead)
def get_user_metric_log(
    metric_id: int, log_id: int, user: User = Depends(get_own_user), db: Session = Depends(get_db)
):
    return get_metric_log(db, user, metric_id, log_id)


@app.delete("/users/{user_id}/metrics/{metric_id}/logs/{log_id}")
def delete_user_metric_log(
    metric_id: int, log_id: int, user: User = Depends(get_own_user), db: Session = Depends(get_db)
):
    db.delete(get_metric_log(db, user, metric_id, log_id))
    db.commit()
    return {"message": "Log deleted successfully"}


# ---------------------------------------------------------------- chats

@app.post("/chats/{user_id}", response_model=ChatRead)
def create_chat(chat: ChatCreate, user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    db_chat = Chat(title=chat.title, user_id=user.id)
    db.add(db_chat)
    db.commit()
    db.refresh(db_chat)
    return db_chat


@app.get("/chats/{user_id}", response_model=list[ChatRead])
def read_chats(user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    return db.query(Chat).filter(Chat.user_id == user.id).all()


@app.get("/chats/{user_id}/{chat_id}", response_model=ChatRead)
def read_chat(chat_id: int, user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    return get_chat(db, user, chat_id)


@app.post("/chats/{user_id}/{chat_id}", response_model=MessageRead)
def create_message(
    chat_id: int, message: MessageCreate, user: User = Depends(get_own_user), db: Session = Depends(get_db)
):
    chat = get_chat(db, user, chat_id)
    history = db.query(Message).filter(Message.chat_id == chat.id).order_by(Message.id).all()

    system_prompt = (
        "You are a smart life coach named AIfred, tasked to help the users. "
        "You are to give accurate information with a friendly approach. "
        "You cannot give any Markdown syntax except the <think> </think> tags for your own use "
        "and the users will not see the text in them. Dont use bullet points dont use bold texts. "
        "Just give short and informative response. "
        "Your main objective is to help users in their fitness adventure.\n"
        + describe_user(db, user)
        + f"Current Chat: {chat.title}, "
    )
    reply = ask_llm(
        [{"role": "system", "content": system_prompt}]
        + [{"role": "assistant" if m.is_ai else "user", "content": m.content} for m in history]
        + [{"role": "user", "content": message.content}]
    )

    # both are saved only after the model has answered, so a failed message can simply be sent again
    db.add(Message(chat_id=chat.id, content=message.content))
    db.flush()
    db_reply = Message(chat_id=chat.id, content=reply, is_ai=1)
    db.add(db_reply)
    db.commit()
    db.refresh(db_reply)
    return db_reply


@app.put("/chats/{user_id}/{chat_id}", response_model=ChatRead)
def update_chat(
    chat_id: int, updated: ChatCreate, user: User = Depends(get_own_user), db: Session = Depends(get_db)
):
    chat = get_chat(db, user, chat_id)
    chat.title = updated.title
    db.commit()
    db.refresh(chat)
    return chat


@app.delete("/chats/{user_id}/{chat_id}")
def delete_chat(chat_id: int, user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    db.delete(get_chat(db, user, chat_id))  # its messages are deleted with it
    db.commit()
    return {"message": "Chat deleted successfully"}


@app.delete("/chats/{user_id}/{chat_id}/{message_id}")
def delete_message(
    chat_id: int, message_id: int, user: User = Depends(get_own_user), db: Session = Depends(get_db)
):
    chat = get_chat(db, user, chat_id)
    message = db.query(Message).filter(Message.id == message_id, Message.chat_id == chat.id).first()
    if not message:
        raise HTTPException(status_code=404, detail="Message not found")

    # delete the message and everything after it
    db.query(Message).filter(Message.chat_id == chat.id, Message.id >= message_id).delete()
    db.commit()
    return {"message": "Message deleted successfully"}


# ---------------------------------------------------------------- suggestions

@app.get("/users/{user_id}/suggestions", response_model=UserSuggestionResponse)
def get_suggestions(user: User = Depends(get_own_user), db: Session = Depends(get_db)):
    prompt = (
        "You are a smart life coach named AIfred, tasked to help the users. "
        "You are to give accurate information using the json format. "
        "We expect you to give us 4 workout suggestions and 4 nutritional suggestions based on these "
        "user data in a json dictionary with 8 string children. workout_1, workout_2, workout_3, "
        "workout_4, nutrition_1, nutrition_2, nutrition_3, nutrition_4. "
        "If you need to reason about the user data or think about it, use the <think> </think> tags. "
        "No comment lines, no explanation, no markdown please. "
        + describe_user(db, user)
    )
    reply = ask_llm([{"role": "system", "content": prompt}])
    reply = re.sub(r"<think>.*?</think>", "", reply, flags=re.DOTALL)
    reply = reply.replace("```json", "").replace("```", "")

    try:
        suggestions = json.loads(reply)
        return UserSuggestionResponse(
            id=user.id,
            username=user.username,
            **{f"workout_suggestion_{i}": suggestions[f"workout_{i}"] for i in range(1, 5)},
            **{f"nutrition_suggestion_{i}": suggestions[f"nutrition_{i}"] for i in range(1, 5)},
        )
    except (ValueError, KeyError, TypeError):
        raise HTTPException(status_code=502, detail="The language model returned an invalid answer")
