from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from app.core.dependencies import get_db, get_current_user
from app.models.notification import Notification
from app.models.user import User
from app.models.item import Item

router = APIRouter(prefix="/notifications", tags=["Notifications"])

@router.get("/")
def get_notifications(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)   # ✅ get logged in user
):
    notifications = db.query(Notification)\
        .filter(Notification.user_id == str(current_user.id))\
        .order_by(Notification.created_at.desc())\
        .all()

    out = []
    for n in notifications:
        item_image_url = None
        if n.item_id:
            row = db.query(Item).filter(Item.id == n.item_id).first()
            if row:
                item_image_url = row.image_url
        out.append({
            "id":              n.id,
            "user_id":         n.user_id,
            "item_id":         n.item_id,
            "matched_item_id": n.matched_item_id,
            "message":         n.message,
            "is_read":         n.is_read,
            "created_at":      str(n.created_at),
            "item_image_url":  item_image_url,
        })
    return out