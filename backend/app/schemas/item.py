from pydantic import BaseModel
from typing import Optional
from datetime import date

class ItemCreate(BaseModel):
    name: str
    description: str
    type: str
    location: str
    date: date
    image_url: Optional[str] = None
    user_id: Optional[str] = None