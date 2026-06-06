from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from app.services.matching import calculate_score
from app.schemas.item import ItemCreate
from app.models.item import Item
from app.models.match import Match
from app.models.notification import Notification
from app.core.dependencies import get_db, get_current_user
from app.models.user import User
from datetime import datetime, timezone, timedelta

router = APIRouter(prefix="/items", tags=["Items"])

@router.post("/")
def create_item(item: ItemCreate, db: Session = Depends(get_db)):
    new_item = Item(
        user_id=item.user_id,
        name=item.name,
        description=item.description,
        type=item.type,
        location=item.location,
        date=item.date,
        image_url=item.image_url
    )
    db.add(new_item)
    db.commit()
    db.refresh(new_item)

    opposite_type = "found" if new_item.type == "lost" else "lost"
    existing_items = db.query(Item).filter(Item.type == opposite_type).all()

    matches = []
    for existing in existing_items:

        # ✅ Skip self-matching (same user)
        if (existing.user_id and new_item.user_id and
                existing.user_id == new_item.user_id):
            continue

        scores = calculate_score(new_item, existing)
        if scores["total"] <= 0.5:
            continue

        # ✅ Skip if this exact pair already matched
        already_matched = db.query(Match).filter(
            ((Match.item1_id == new_item.id) &
             (Match.item2_id == existing.id)) |
            ((Match.item1_id == existing.id) &
             (Match.item2_id == new_item.id))
        ).first()
        if already_matched:
            continue

        # Save match
        db.add(Match(
            item1_id=new_item.id,
            item2_id=existing.id,
            score=scores["total"],
            text_score=scores["text_score"],
            image_score=scores["image_score"]
        ))

        # ✅ Notify owner of existing matched item
        # Check: has this user already been notified about THIS specific pair?
        if existing.user_id:
            pair_notified = db.query(Notification).filter(
                Notification.user_id == existing.user_id,
                Notification.item_id == existing.id,
                Notification.matched_item_id == new_item.id
            ).first()
            if not pair_notified:
                db.add(Notification(
                    user_id=existing.user_id,
                    item_id=existing.id,
                    matched_item_id=new_item.id,
                    message=(
                        f"Match found for your {existing.type} item "
                        f"'{existing.name}' — score: {scores['total']}"
                    )
                ))

        # ✅ Notify the person who just posted
        if new_item.user_id:
            pair_notified2 = db.query(Notification).filter(
                Notification.user_id == new_item.user_id,
                Notification.item_id == new_item.id,
                Notification.matched_item_id == existing.id
            ).first()
            if not pair_notified2:
                db.add(Notification(
                    user_id=new_item.user_id,
                    item_id=new_item.id,
                    matched_item_id=existing.id,
                    message=(
                        f"Your {new_item.type} item '{new_item.name}' "
                        f"matched with '{existing.name}' "
                        f"— score: {scores['total']}"
                    )
                ))

        matches.append({
            "matched_item_id": existing.id,
            "text_score":      scores["text_score"],
            "image_score":     scores["image_score"],
            "total_score":     scores["total"]
        })

    db.commit()
    return {"item": new_item, "matches": matches}

@router.get("/")
def get_items(db: Session = Depends(get_db)):
    now = datetime.now(timezone.utc)
    one_day_ago = now - timedelta(days=1)

    # Auto-delete items resolved more than 1 day ago
    db.query(Item).filter(
        Item.status == "resolved",
        Item.resolved_at <= one_day_ago
    ).delete()
    db.commit()

    # Return only active items
    items = db.query(Item).filter(Item.status == "active").all()

    result = []
    for item in items:
        owner = db.query(User).filter(User.id == item.user_id).first()
        result.append({
            "id":          item.id,
            "name":        item.name,
            "description": item.description,
            "type":        item.type,
            "location":    item.location,
            "date":        str(item.date) if item.date else "",
            "image_url":   item.image_url,
            "status":      item.status,
            "user_id":     item.user_id,
            "user_name":   owner.name  if owner else "Unknown",
            "user_email":  owner.email if owner else "Unknown",
            "user_phone":  owner.phone if owner else "Not provided",
        })
    return result

@router.get("/{item_id}")
def get_item(item_id: str, db: Session = Depends(get_db)):
    return db.query(Item).filter(Item.id == item_id).first()

@router.put("/{item_id}")
def update_item(item_id: str, item: ItemCreate, db: Session = Depends(get_db)):
    db_item = db.query(Item).filter(Item.id == item_id).first()
    db_item.name = item.name
    db_item.description = item.description
    db_item.type = item.type
    db_item.location = item.location
    db_item.date = item.date
    db.commit()
    return db_item

@router.delete("/{item_id}")
def delete_item(item_id: str, db: Session = Depends(get_db)):
    db_item = db.query(Item).filter(Item.id == item_id).first()
    db.delete(db_item)
    db.commit()
    return {"message": "Item deleted"}
    
@router.patch("/{item_id}/resolve")
def resolve_item(
    item_id: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    item = db.query(Item).filter(Item.id == item_id).first()
    if not item:
        raise HTTPException(status_code=404, detail="Item not found")
    if item.user_id != current_user.id:
        raise HTTPException(
            status_code=403,
            detail="Forbidden: you can only resolve your own items",
        )
    item.status = "resolved"
    item.resolved_at = datetime.now(timezone.utc)
    db.commit()
    return {"message": "Item resolved successfully"}