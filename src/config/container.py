"""Monta os objetos da aplicação e gerencia as sessões de persistência."""

import os
from collections.abc import Generator

from fastapi import Depends

from src.application.services import WmsService
from src.config.request_context import RequestContext, get_request_context
from src.infrastructure.events import InMemoryEventPublisher
from src.infrastructure.memory import InMemoryStore
from src.infrastructure.postgres.products import PostgresProductRepository

# Mantidos para os testes existentes.
store = InMemoryStore()
publisher = InMemoryEventPublisher()

storage = os.environ.get("WMS_STORAGE", "memory").strip().lower()

product_repository = None

if storage == "postgres":
    product_repository = PostgresProductRepository()
elif storage != "memory":
    raise ValueError(f"Armazenamento não suportado: {storage}")

service = WmsService(store, publisher, product_repository)


def get_service(
    context: RequestContext = Depends(get_request_context),
) -> Generator[WmsService, None, None]:
    """Fornece um serviço com sessão independente por requisição.

    Com PostgreSQL, o armazenamento é isolado pela empresa do usuário autenticado.
    """

    database_url = os.getenv("DATABASE_URL")

    if not database_url:
        yield service
        return

    from src.infrastructure.database import SessionLocal
    from src.infrastructure.postgres.store import PostgresStore

    session = SessionLocal()

    try:
        postgres_store = PostgresStore(session, context.empresa_id)
        request_service = WmsService(postgres_store, publisher)

        yield request_service

        postgres_store.flush()
        session.commit()

    except Exception:
        session.rollback()
        raise

    finally:
        session.close()


def reset() -> None:
    """Zera o estado em memória. Utilizado pelos testes."""
    store.reset()
    publisher.reset()
