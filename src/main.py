import asyncio
import logging
import os
import sys
from pathlib import Path

from dotenv import load_dotenv
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text

SRC_DIR = Path(__file__).resolve().parent
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))

load_dotenv(SRC_DIR.parent / ".envs" / ".env")

from auth.routes import router as auth_router
from core.database import Base, engine
from publication.routes import router as publication_router
from users.routes import router as users_router

logger = logging.getLogger(__name__)

origins = os.getenv("ALLOW_ORIGINS", "http://localhost:3000").split(",")
debug = os.getenv("DEBUG", "false").lower() == "true"
title = os.getenv("API_TITLE", "API").capitalize()
description = os.getenv("DESCRIPTION", "DESCRIPTION").capitalize()

app = FastAPI(title=title, description=description, debug=debug)

if len(origins) == 0:
    logger.warning("O fallback está ativo, verifique a configuração do arquivo .env.")

app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=os.getenv("ALLOW_CREDENTIALS", "true").lower() == "true",
    allow_methods=os.getenv("ALLOW_METHODS", "GET,PUT,POST,PATCH,DELETE").split(","),
    allow_headers=os.getenv("ALLOW_HEADERS", "*").split(","),
)

app.include_router(auth_router)
app.include_router(users_router)
app.include_router(publication_router)


@app.on_event("startup")
async def startup():
    for attempt in range(1, 11):
        try:
            async with engine.begin() as conn:
                await conn.run_sync(Base.metadata.create_all)
                for table in ("users", "publications", "comments"):
                    await conn.execute(
                        text(
                            f"ALTER TABLE IF EXISTS {table} "
                            "ADD COLUMN IF NOT EXISTS is_active "
                            "BOOLEAN NOT NULL DEFAULT TRUE"
                        )
                    )
                logger.info("Banco de dados conectado com sucesso")
                return
        except Exception as error:
            logger.warning(
                "Tentativa %d/10 de conexão ao banco falhou: %s", attempt, error
            )
            if attempt < 10:
                await asyncio.sleep(2)

    raise RuntimeError("Não foi possível conectar ao banco de dados após 10 tentativas")
