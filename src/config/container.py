
"""Monta os objetos da aplicação e gerencia as sessões de persistência."""

import os
from collections.abc import Generator

from src.application.services import WmsService
from src.infrastructure.events import InMemoryEventPublisher
from src.infrastructure.memory import InMemoryStore

# Mantidos para os testes existentes.
store = InMemoryStore()
publisher = InMemoryEventPublisher()
service = WmsService(store, publisher)


def get_service() -> Generator[WmsService, None, None]:
    """Fornece um serviço com sessão independente por requisição."""

    database_url = os.getenv("DATABASE_URL")

    if not database_url:
        yield service
        return

    from src.infrastructure.database import SessionLocal
    from src.infrastructure.postgres import PostgresStore

    session = SessionLocal()

    try:
        postgres_store = PostgresStore(session)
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
