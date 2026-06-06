from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session
from app.core.dependencies import get_db
from app.models.match import Match
from app.models.item import Item
from app.models.user import User

router = APIRouter(prefix="/matches", tags=["Matches"])

@router.get("/")
def get_matches(item_id: str = Query(...), db: Session = Depends(get_db)):
    matches = db.query(Match).filter(
        (Match.item1_id == item_id) | (Match.item2_id == item_id)
    ).order_by(Match.score.desc()).all()

    result = []
    for m in matches:
        other_id = m.item2_id if m.item1_id == item_id else m.item1_id
        other_item = db.query(Item).filter(Item.id == other_id).first()
        if not other_item:
            continue

        # Get contact info of the person who posted the matched item
        owner = db.query(User).filter(User.id == other_item.user_id).first()

        result.append({
            "match_id":    m.id,
            "total_score": m.score,
            "text_score":  m.text_score,
            "image_score": m.image_score,
            "matched_item": {
                "id":          other_item.id,
                "name":        other_item.name,
                "description": other_item.description,
                "type":        other_item.type,
                "location":    other_item.location,
                "date":        str(other_item.date),
                "image_url":   other_item.image_url,
            },
            "contact": {
                "name":  owner.name  if owner else "Unknown",
                "email": owner.email if owner else "Unknown",
                "phone": owner.phone if owner else "Not provided",
            }
        })
    return result