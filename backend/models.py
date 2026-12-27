from sqlalchemy import Column, Integer, String, Float, Enum, DateTime, ForeignKey, Date
from sqlalchemy.orm import relationship, Mapped

from config import Base
from enums import Role, Status, MetricType

from datetime import datetime, timezone
from typing import List

class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True, index=True)
    username = Column(String, index=True)
    firstName = Column(String, nullable=True)
    lastName = Column(String, nullable=True)
    birthDate = Column(String, nullable=True)
    email = Column(String)
    password = Column(String)
    phoneNumber = Column(String, nullable=True)
    gender = Column(String, nullable=True)
    profilePicturePath = Column(String, nullable=True)
    role = Column(Enum(Role), default=Role.user)
    status = Column(Enum(Status), default=Status.active)
    createdDate = Column(Date, default=lambda: datetime.now(timezone.utc))
    bio = Column(String, nullable=True)
    lastLoginDate = Column(Date, default=lambda: datetime.now(timezone.utc))
    streak = Column(Integer, default=0)
    height = Column(Float, nullable=True)
    specialHealthConditions = Column(String, nullable=True)

    chats: Mapped[List["Chat"]] = relationship("Chat", back_populates="user", cascade="all, delete-orphan")
    metric_collections: Mapped[List["MetricCollection"]] = relationship("MetricCollection", back_populates="user", cascade="all, delete-orphan")

class Follow(Base):
    __tablename__ = "follows"
    id = Column(Integer, primary_key=True, index=True)
    follower_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    followed_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    timestamp = Column(DateTime, default=lambda: datetime.now(timezone.utc))

    follower: Mapped["User"] = relationship("User", foreign_keys=[follower_id], backref="following")
    followed: Mapped["User"] = relationship("User", foreign_keys=[followed_id], backref="followers")

class MetricLog(Base):
    __tablename__ = "metric_logs"
    id = Column(Integer, primary_key=True, index=True)
    timestamp = Column(DateTime, default=lambda: datetime.now(timezone.utc))
    value = Column(Float, nullable=False)
    metric_collection_id = Column(Integer, ForeignKey("metric_collections.id"), nullable=False)

    metric_collection: Mapped["MetricCollection"] = relationship("MetricCollection", back_populates="logs")


class MetricCollection(Base):
    __tablename__ = "metric_collections"
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    unit = Column(String, nullable=False)
    alt_text = Column(String, nullable=True)
    metric_type = Column(String, nullable=False)
    min_value = Column(Float, nullable=True)
    max_value = Column(Float, nullable=True)
    emoji = Column(String, default="🚀")

    user: Mapped["User"] = relationship("User", back_populates="metric_collections")
    logs: Mapped[List["MetricLog"]] = relationship("MetricLog", back_populates="metric_collection", cascade="all, delete-orphan")


class Chat(Base):
    __tablename__ = "chats"
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    title = Column(String, nullable=False)

    user: Mapped["User"] = relationship("User", back_populates="chats")
    messages: Mapped[List["Message"]] = relationship("Message", back_populates="chat", cascade="all, delete-orphan")

class Message(Base):
    __tablename__ = "messages"
    id = Column(Integer, primary_key=True, index=True)
    chat_id = Column(Integer, ForeignKey("chats.id"), nullable=False)
    content = Column(String, nullable=False)
    timestamp = Column(DateTime, default=lambda: datetime.now(timezone.utc))
    is_ai = Column(Integer, default=0)  # 0 for user, 1 for AI

    chat: Mapped["Chat"] = relationship("Chat", back_populates="messages")
