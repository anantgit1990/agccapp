from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from . import db
from .config import get_settings
from .routers import agent, agent_onboarding, auth, bank, config, customer, lead_checks, team


@asynccontextmanager
async def lifespan(_: FastAPI):
    await db.connect()
    yield
    await db.disconnect()


app = FastAPI(title="AG Capital Connect API", version="0.1.0", lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=get_settings().cors_origins,
    allow_methods=["*"],
    allow_headers=["*"],
)
app.include_router(auth.router)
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
