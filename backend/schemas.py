from pydantic import BaseModel, ConfigDict, EmailStr, field_validator
from typing import Optional, List
from datetime import date, datetime

from enums import Role, Status, MetricType


def check_birth_date(value):
    if value is not None:
        try:
            date.fromisoformat(value)
        except ValueError:
            raise ValueError("Invalid date format. Use YYYY-MM-DD.")
    return value


# Shared fields
class UserBase(BaseModel):
    username: str
    firstName: str
    lastName: str
    birthDate: str # YYYY-MM-DD
    email: EmailStr
    gender: str
    height: Optional[float] = None

    _check_birth_date = field_validator("birthDate")(check_birth_date)


# For user registration
class UserCreate(UserBase):
    password: str


# What users can update themselves. Any other field (role, status, password, streak...) is rejected.
class UserSelfUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    username: Optional[str] = None
    firstName: Optional[str] = None
    lastName: Optional[str] = None
    birthDate: Optional[str] = None
    email: Optional[EmailStr] = None
    gender: Optional[str] = None
    height: Optional[float] = None
    phoneNumber: Optional[str] = None
    bio: Optional[str] = None
    specialHealthConditions: Optional[str] = None

    _check_birth_date = field_validator("birthDate")(check_birth_date)


# A user's own profile. Never return this for someone else.
class UserResponse(UserBase):
    id: int
    createdDate: date
    phoneNumber: Optional[str] = None
    profilePicturePath: Optional[str] = None
    bio: Optional[str] = None
    role: Role
    status: Status
    specialHealthConditions: Optional[str] = None
    lastLoginDate: Optional[date] = None
    streak: Optional[int] = None

# What other users can see: leaderboard, follow lists and suggestions
class UserCardResponse(BaseModel):
    id: int
    username: str
    firstName: str
    lastName: str
    profilePicturePath: Optional[str] = None
    role: Role
    streak: int = 0
    activeToday: bool = False


class ChatCreate(BaseModel):
    title: str

class MessageCreate(BaseModel):
    content: str

class MessageRead(BaseModel):
    id: int
    content: str
    timestamp: datetime
    is_ai: bool

    model_config = ConfigDict(from_attributes=True)


class ChatRead(BaseModel):
    id: int
    title: str
    messages: List[MessageRead] = []

    model_config = ConfigDict(from_attributes=True)


# metric collection
class MetricCollectionCreate(BaseModel):
    unit: str
    alt_text: Optional[str] = None
    metric_type: MetricType
    min_value: Optional[float] = None
    max_value: Optional[float] = None
    emoji: Optional[str] = "🚀"

class MetricLogCreate(BaseModel):
    value: float
    timestamp: Optional[datetime] = None


class MetricLogRead(BaseModel):
    id: int
    value: float
    timestamp: datetime

    model_config = ConfigDict(from_attributes=True)

class MetricCollectionRead(BaseModel):
    id: int
    unit: str
    alt_text: Optional[str] = None
    metric_type: MetricType
    min_value: Optional[float] = None
    max_value: Optional[float] = None
    emoji: Optional[str] = "🚀"
    logs: List[MetricLogRead] = []

    model_config = ConfigDict(from_attributes=True)


class MetricCollectionUpdate(BaseModel):
    unit: Optional[str] = None
    alt_text: Optional[str] = None
    metric_type: Optional[MetricType] = None
    min_value: Optional[float] = None
    max_value: Optional[float] = None
    emoji: Optional[str] = None


# get user suggestions
class UserSuggestionResponse(BaseModel):
    id: int
    username: str

    workout_suggestion_1: Optional[str] = None
    workout_suggestion_2: Optional[str] = None
    workout_suggestion_3: Optional[str] = None
    workout_suggestion_4: Optional[str] = None

    nutrition_suggestion_1: Optional[str] = None
    nutrition_suggestion_2: Optional[str] = None
    nutrition_suggestion_3: Optional[str] = None
    nutrition_suggestion_4: Optional[str] = None

# get user stats
class UserStatsResponse(BaseModel):
    id: int
    username: str
    streak: int = 0
    bmi: Optional[str] = None
    weight: Optional[str] = None
    height: Optional[str] = None
    muscleMass: Optional[str] = None


class PredictionResponse(BaseModel):
    muscular: str
    healthy: str
    fat: str
