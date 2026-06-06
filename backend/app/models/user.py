from sqlalchemy import Column, String
from app.database import Base
import uuid

class User(Base):
    __tablename__ = "users"

    id            = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    name          = Column(String(100), nullable=False)
    email         = Column(String(100), unique=True, nullable=False)
    password_hash = Column(String(255), nullable=False)
    phone         = Column(String(20), nullable=True)   # ✅ add this