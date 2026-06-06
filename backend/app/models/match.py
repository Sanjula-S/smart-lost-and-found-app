from sqlalchemy import Column, String, Float, DateTime
from sqlalchemy.sql import func
from app.database import Base
import uuid

class Match(Base):
    __tablename__ = "matches"

    id         = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    item1_id   = Column(String(36))
    item2_id   = Column(String(36))
    score      = Column(Float)
    text_score  = Column(Float, nullable=True)
    image_score = Column(Float, nullable=True)
    created_at  = Column(DateTime(timezone=True), server_default=func.now())