import os
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import func
from sqlalchemy.orm import Session

from app.core.dependencies import get_db, get_admin_user
from app.core.security import create_access_token
from app.models.item import Item
from app.models.match import Match
from app.models.notification import Notification
from app.models.user import User
from pydantic import BaseModel, ConfigDict

router = APIRouter(prefix="/admin", tags=["Admin"])


def _admin_email() -> str:
    # Empty env value must not win over default (getenv returns "" if set empty).
    return (os.getenv("ADMIN_EMAIL") or "").strip() or "admin@lostfound.com"


def _admin_password() -> str:
    return (os.getenv("ADMIN_PASSWORD") or "").strip() or "Admin@123"


class AdminLoginBody(BaseModel):
    """Body for POST /admin/login. Password is case-sensitive and includes @."""

    model_config = ConfigDict(
        json_schema_extra={
            "example": {
                "email": "admin@lostfound.com",
                "password": "Admin@123",
            }
        }
    )

    email: str
    password: str


class AdminStatsResponse(BaseModel):
    """Dashboard counters (OpenAPI schema for Swagger)."""

    total_items: int
    total_matches: int
    total_resolved: int
    total_users: int


@router.post("/login")
def admin_login(body: AdminLoginBody):
    email = body.email.strip()
    pwd = body.password.strip()
    if email != _admin_email() or pwd != _admin_password():
        raise HTTPException(status_code=400, detail="Invalid admin credentials")
    token = create_access_token({"sub": email, "role": "admin"})
    return {"access_token": token, "token_type": "bearer"}


def _item_dict(item: Item, owner: Optional[User]) -> dict:
    return {
        "id": item.id,
        "user_id": item.user_id,
        "name": item.name,
        "description": item.description,
        "type": item.type,
        "location": item.location,
        "date": str(item.date) if item.date else "",
        "image_url": item.image_url,
        "status": item.status,
        "resolved_at": str(item.resolved_at) if item.resolved_at else None,
        "created_at": str(item.created_at) if item.created_at else "",
        "user_name": owner.name if owner else "Unknown",
        "user_email": owner.email if owner else "Unknown",
        "user_phone": owner.phone if owner else "Not provided",
    }


@router.get("/items")
def admin_list_items(
    db: Session = Depends(get_db),
    _: dict = Depends(get_admin_user),
):
    items = db.query(Item).order_by(Item.created_at.desc()).all()
    out = []
    for item in items:
        owner = (
            db.query(User).filter(User.id == item.user_id).first()
            if item.user_id
            else None
        )
        out.append(_item_dict(item, owner))
    return out


@router.delete("/items/{item_id}")
def admin_delete_item(
    item_id: str,
    db: Session = Depends(get_db),
    _: dict = Depends(get_admin_user),
):
    item = db.query(Item).filter(Item.id == item_id).first()
    if not item:
        raise HTTPException(status_code=404, detail="Item not found")
    db.query(Match).filter(
        (Match.item1_id == item_id) | (Match.item2_id == item_id)
    ).delete(synchronize_session=False)
    db.query(Notification).filter(
        (Notification.item_id == item_id)
        | (Notification.matched_item_id == item_id)
    ).delete(synchronize_session=False)
    db.delete(item)
    db.commit()
    return {"message": "Item deleted"}


def _match_bundle(db: Session, m: Match) -> Optional[dict]:
    i1 = db.query(Item).filter(Item.id == m.item1_id).first()
    i2 = db.query(Item).filter(Item.id == m.item2_id).first()
    if not i1 or not i2:
        return None
    u1 = db.query(User).filter(User.id == i1.user_id).first() if i1.user_id else None
    u2 = db.query(User).filter(User.id == i2.user_id).first() if i2.user_id else None
    return {
        "id": m.id,
        "score": m.score,
        "text_score": m.text_score,
        "image_score": m.image_score,
        "created_at": str(m.created_at) if m.created_at else "",
        "item1": _item_dict(i1, u1),
        "item2": _item_dict(i2, u2),
    }


@router.get("/matches")
def admin_list_matches(
    db: Session = Depends(get_db),
    _: dict = Depends(get_admin_user),
):
    matches = db.query(Match).order_by(Match.created_at.desc()).all()
    result = []
    for m in matches:
        bundle = _match_bundle(db, m)
        if bundle:
            result.append(bundle)
    return result


@router.delete("/matches/{match_id}")
def admin_delete_match(
    match_id: str,
    db: Session = Depends(get_db),
    _: dict = Depends(get_admin_user),
):
    m = db.query(Match).filter(Match.id == match_id).first()
    if not m:
        raise HTTPException(status_code=404, detail="Match not found")
    db.delete(m)
    db.commit()
    return {"message": "Match deleted"}


@router.get("/users")
def admin_list_users(
    db: Session = Depends(get_db),
    _: dict = Depends(get_admin_user),
):
    users = db.query(User).order_by(User.email).all()
    return [
        {
            "id": u.id,
            "name": u.name,
            "email": u.email,
            "phone": u.phone,
        }
        for u in users
    ]


@router.get(
    "/stats",
    response_model=AdminStatsResponse,
    summary="Dashboard statistics",
    description=(
        "Auth is the **X-Admin-Token** header (shown in Swagger **Authorize** as *Admin token*). "
        "Run `POST /admin/login`, copy `access_token`, paste it there, then execute this request."
    ),
)
def admin_stats(
    db: Session = Depends(get_db),
    _: dict = Depends(get_admin_user),
):
    total_items = db.query(func.count(Item.id)).scalar() or 0
    total_matches = db.query(func.count(Match.id)).scalar() or 0
    total_resolved = (
        db.query(func.count(Item.id)).filter(Item.status == "resolved").scalar() or 0
    )
    total_users = db.query(func.count(User.id)).scalar() or 0
    return {
        "total_items": int(total_items),
        "total_matches": int(total_matches),
        "total_resolved": int(total_resolved),
        "total_users": int(total_users),
    }


@router.get("/notifications")
def admin_list_notifications(
    db: Session = Depends(get_db),
    _: dict = Depends(get_admin_user),
):
    rows = db.query(Notification).order_by(Notification.created_at.desc()).all()
    return [
        {
            "id": n.id,
            "user_id": n.user_id,
            "item_id": n.item_id,
            "matched_item_id": n.matched_item_id,
            "message": n.message,
            "is_read": n.is_read,
            "created_at": str(n.created_at),
        }
        for n in rows
    ]


@router.delete("/notifications/{notification_id}")
def admin_delete_notification(
    notification_id: str,
    db: Session = Depends(get_db),
    _: dict = Depends(get_admin_user),
):
    n = db.query(Notification).filter(Notification.id == notification_id).first()
    if not n:
        raise HTTPException(status_code=404, detail="Notification not found")
    db.delete(n)
    db.commit()
    return {"message": "Notification deleted"}
