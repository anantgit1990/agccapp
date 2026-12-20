from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from . import db
from .config import get_settings
from .routers import agent, agent_onboarding, auth, bank, config, customer, lead_checks, team, web_auth


@asynccontextmanager
async def lifespan(_: FastAPI):
    await db.connect()
    yield
    await db.disconnect()


app = FastAPI(title="AG Capital Connect API", version="0.1.0", lifespan=lifespan)
_origins = get_settings().cors_origins
app.add_middleware(
    CORSMiddleware,
    allow_origins=_origins,
    # Credentials (the staff web app's refresh cookie) only with an explicit origin list. The web
    # app is meant to be served from the API's own origin, where CORS does not apply at all.
    allow_credentials="*" not in _origins,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.middleware("http")
async def security_headers(request, call_next):
    response = await call_next(request)
    response.headers.setdefault("X-Content-Type-Options", "nosniff")
    response.headers.setdefault("Referrer-Policy", "no-referrer")
    return response


app.include_router(auth.router)
app.include_router(web_auth.router)
app.include_router(customer.router)
app.include_router(bank.router)
app.include_router(agent.router)
app.include_router(agent_onboarding.router)
app.include_router(team.router)
app.include_router(lead_checks.agent_router)
app.include_router(lead_checks.team_router)
app.include_router(config.router)
app.include_router(config.lookups_router)


@app.get("/health", tags=["meta"])
async def health():
    return {"status": "ok"}
