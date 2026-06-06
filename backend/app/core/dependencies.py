from fastapi import Depends, HTTPException
from fastapi.security import APIKeyHeader, OAuth2PasswordBearer
from jose import jwt, JWTError
from sqlalchemy.orm import Session
from app.database import SessionLocal
from app.models.user import User

SECRET_KEY = "injlro3D"   # must match security.py
ALGORITHM = "HS256"

# Used by /notifications etc. Swagger "Authorize" → this flow calls POST /auth/login (real users in DB only).
oauth2_scheme = OAuth2PasswordBearer(
    tokenUrl="/auth/login",
    scheme_name="User login (POST /auth/login)",
    description=(
        "Registered campus users only (email + password stored in MySQL). "
        "Do not use this for admin — admin is not in the users table. "
        "For /admin/* use **Admin token** (API key header) instead."
    ),
)

# Swagger UI often hides HTTP Bearer next to OAuth2; an API key shows as its own row in Authorize.
admin_token_header = APIKeyHeader(
    name="X-Admin-Token",
    scheme_name="Admin token (X-Admin-Token header)",
    description=(
        "1) Run POST /admin/login (JSON). 2) Copy access_token. 3) Click Authorize and fill this field. "
        "4) Call GET /admin/stats. (Same value as curl: -H \"X-Admin-Token: …\".)"
    ),
    auto_error=True,
)


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def get_current_user(
    token: str = Depends(oauth2_scheme),
    db: Session = Depends(get_db),
) -> User:
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        if payload.get("role") == "admin":
            raise HTTPException(
                status_code=401,
                detail="Admin token cannot access user routes",
            )
        email: str = payload.get("sub")
        if email is None:
            raise HTTPException(status_code=401, detail="Invalid token")
    except JWTError:
        raise HTTPException(status_code=401, detail="Invalid token")

    user = db.query(User).filter(User.email == email).first()
    if user is None:
        raise HTTPException(status_code=401, detail="User not found")
    return user


def get_admin_user(admin_token: str = Depends(admin_token_header)) -> dict:
    token = admin_token.strip()
    credentials_exception = HTTPException(
        status_code=401,
        detail="Could not validate admin credentials",
    )
    forbidden_exception = HTTPException(
        status_code=403,
        detail="Not an admin token",
    )
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        if payload.get("role") != "admin":
            raise forbidden_exception
        email: str = payload.get("sub")
        if email is None:
            raise credentials_exception
    except JWTError:
        raise credentials_exception
    return {"email": email, "role": "admin"}
