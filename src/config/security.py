
import os
import hmac

import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer


bearer_scheme = HTTPBearer(
    auto_error=False,
    scheme_name="bearerAuth",
    bearerFormat="JWT",
)


def require_auth(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
) -> dict:
    if credentials is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Credencial de autenticação ausente",
            headers={"WWW-Authenticate": "Bearer"},
        )

    token = credentials.credentials

    # Autenticação de integração por API Key.
    integration_key = os.getenv("INTEGRATION_API_KEY", "")
    integration_empresa_id = os.getenv("INTEGRATION_EMPRESA_ID", "")

    if (
        integration_key
        and integration_empresa_id
        and hmac.compare_digest(token, integration_key)
    ):
        return {
            "auth_type": "integration_api_key",
            "sub": "integration",
            "empresa_id": integration_empresa_id,
        }

    # Autenticação normal por JWT.
    secret = os.getenv("JWT_SECRET")

    if not secret:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Autenticação não configurada",
        )

    try:
        payload = jwt.decode(
            token,
            secret,
            algorithms=["HS256"],
            options={"require": ["exp", "sub", "empresa_id"]},
        )

        if not isinstance(payload.get("sub"), str) or not payload["sub"].strip():
            raise jwt.InvalidTokenError("Identificador de usuário inválido")

        if (
            not isinstance(payload.get("empresa_id"), str)
            or not payload["empresa_id"].strip()
        ):
            raise jwt.InvalidTokenError("Identificador de empresa inválido")

        payload["auth_type"] = "jwt"
        return payload

    except jwt.InvalidTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token ou API Key inválido",
            headers={"WWW-Authenticate": "Bearer"},
        )
