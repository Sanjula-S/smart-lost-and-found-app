from pydantic import BaseModel
from typing import Optional

class UserCreate(BaseModel):
    name: str
    email: str
    password: str
    phone: Optional[str] = None   # ✅ add this

class UserLogin(BaseModel):
    email: str
    password: str