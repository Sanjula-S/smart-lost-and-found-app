from sqlalchemy import Column, String, Text, Date, DateTime
from sqlalchemy.sql import func
from app.database import Base
import uuid

class Item(Base):
    __tablename__ = "items"

    id           = Column(String(36), primary_key=True,
                     default=lambda: str(uuid.uuid4()))
    user_id      = Column(String(36), nullable=True)
    name         = Column(String(255), nullable=False)
    description  = Column(Text, nullable=True)
    type         = Column(String(10), nullable=False)
    location     = Column(String(255), nullable=True)
    date         = Column(Date, nullable=True)
    image_url    = Column(String(500), nullable=True)
    status       = Column(String(20), default="active")  # active, resolved
    resolved_at  = Column(DateTime(timezone=True), nullable=True)
    created_at   = Column(DateTime(timezone=True), server_default=func.now())