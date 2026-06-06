from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from app.routers import auth, items, upload, notifications, matches, admin
from app.database import Base, engine

Base.metadata.create_all(bind=engine)

app = FastAPI(
    title="Smart Lost & Found API",
    description=(
        "**Swagger / Authorize has two different logins.**\n\n"
        "- **User login (POST /auth/login)** — OAuth2 form: email + password of a **registered student** "
        "in the `users` table. Used for normal APIs (e.g. notifications).\n"
        "- **Admin token** — **Not** the OAuth2 form. Run **POST /admin/login** (JSON), copy `access_token`, "
        "then under **Authorize** fill **Admin token (X-Admin-Token header)** (Swagger shows it as an API key). "
        "Or send header `X-Admin-Token: <access_token>`. Admin is not in the database, so OAuth2 will fail for admin email."
    ),
    tags_metadata=[
        {
            "name": "Admin",
            "description": (
                "Use **Admin token (X-Admin-Token header)** in Authorize, not the OAuth2 password form. "
                "OAuth2 calls `/auth/login` and only works for users in the database."
            ),
        },
    ],
)

# ✅ CORS must come FIRST before everything else
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ✅ Static files AFTER cors
app.mount("/uploads", StaticFiles(directory="uploads"), name="uploads")

app.include_router(auth.router)
app.include_router(items.router)
app.include_router(upload.router)
app.include_router(notifications.router)
app.include_router(matches.router)
app.include_router(admin.router)