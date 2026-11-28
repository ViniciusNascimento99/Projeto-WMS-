
from datetime import datetime, timedelta, timezone
import os

import jwt
from fastapi import APIRouter, HTTPException, status
from pydantic import BaseModel, Field
from pwdlib import PasswordHash
from sqlalchemy import text

from src.infrastructure.database import SessionLocal


router = APIRouter(prefix="/auth", tags=["Autenticação"])

password_hash = PasswordHash.recommended()

TOKEN_DURATION_HOURS = 8


class LoginRequest(BaseModel):
    email: str = Field(min_length=5, max_length=255)
    senha: str = Field(min_length=1, max_length=256)


@router.post("/login")
def login(body: LoginRequest):
    email = body.email.strip().lower()
    secret = os.getenv("JWT_SECRET")

    if not secret:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Autenticacao nao configurada",
        )

    session = SessionLocal()

    try:
        result = session.execute(
            text("""
                SELECT
                    u.id,
                    u.nome,
                    u.email,
                    u.senha_hash,
                    u.empresa_id,
                    u.perfil_id,
                    u.status AS usuario_status,
                    e.status AS empresa_status,
                    p.nome AS perfil_nome,
                    p.ativo AS perfil_ativo
                FROM public.usuario u
                JOIN public.empresa e ON e.id = u.empresa_id
                JOIN public.perfil p ON p.id = u.perfil_id
                WHERE LOWER(u.email) = :email
                LIMIT 1
            """),
            {"email": email},
        ).mappings().first()

        if not result:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Email ou senha incorretos",
            )

        try:
            senha_valida = password_hash.verify(
                body.senha,
                result["senha_hash"],
            )
        except Exception:
            senha_valida = False

        if not senha_valida:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Email ou senha incorretos",
            )

        if result["usuario_status"] != "ATIVO":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Usuario bloqueado",
            )

        if result["empresa_status"] != "ATIVA":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Empresa nao esta ativa",
            )

        if not result["perfil_ativo"]:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Perfil de acesso inativo",
            )

        agora = datetime.now(timezone.utc)
        expiracao = agora + timedelta(hours=TOKEN_DURATION_HOURS)

        token = jwt.encode(
            {
                "sub": str(result["id"]),
                "email": result["email"],
                "empresa_id": str(result["empresa_id"]),
                "perfil_id": str(result["perfil_id"]),
                "exp": expiracao,
                "iat": agora,
            },
            secret,
            algorithm="HS256",
        )

        return {
            "access_token": token,
            "token_type": "bearer",
            "expires_in": TOKEN_DURATION_HOURS * 3600,
            "usuario": {
                "id": str(result["id"]),
                "nome": result["nome"],
                "email": result["email"],
                "perfil": result["perfil_nome"],
            },
        }

    finally:
        session.close()
