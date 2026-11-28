
"""Cria o primeiro administrador do SIG-Log WMS."""

import getpass
import re

from pwdlib import PasswordHash
from sqlalchemy import text

from src.infrastructure.database import SessionLocal


password_hasher = PasswordHash.recommended()


def solicitar_dados():
    print("\n=== CONFIGURACAO DO PRIMEIRO ADMINISTRADOR ===")

    nome = input("Nome completo: ").strip()
    if not nome or len(nome) > 150:
        raise ValueError("Informe um nome com ate 150 caracteres.")

    email = input("Email: ").strip().lower()
    if (
        len(email) > 255
        or not re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", email)
    ):
        raise ValueError("Informe um endereco de email valido.")

    senha = getpass.getpass("Crie uma senha (minimo 12 caracteres): ")
    confirmacao = getpass.getpass("Confirme a senha: ")

    if len(senha) < 12:
        raise ValueError("A senha precisa ter pelo menos 12 caracteres.")

    if len(senha) > 256:
        raise ValueError("A senha deve ter no maximo 256 caracteres.")

    if senha != confirmacao:
        raise ValueError("As senhas nao conferem.")

    return nome, email, senha


def criar_administrador():
    nome, email, senha = solicitar_dados()
    senha_hash = password_hasher.hash(senha)

    with SessionLocal() as session:
        with session.begin():
            # Impede duas inicializacoes simultaneas.
            session.execute(
                text("SELECT pg_advisory_xact_lock(731904281)")
            )

            total_usuarios = session.execute(
                text("SELECT COUNT(*) FROM public.usuario")
            ).scalar_one()

            if total_usuarios > 0:
                raise RuntimeError(
                    "Ja existe usuario cadastrado. "
                    "A inicializacao do primeiro administrador foi encerrada."
                )

            empresas = session.execute(
                text("""
                    SELECT id, razao_social
                    FROM public.empresa
                    WHERE status = 'ATIVA'
                    ORDER BY razao_social
                """)
            ).mappings().all()

            if not empresas:
                raise RuntimeError(
                    "Nenhuma empresa ativa foi encontrada."
                )

            print("\nEmpresas ativas:")
            for indice, empresa in enumerate(empresas, start=1):
                print(f"{indice}. {empresa['razao_social']}")

            escolha = input(
                "\nDigite o numero da empresa: "
            ).strip()

            if not escolha.isdigit():
                raise ValueError("Selecao de empresa invalida.")

            indice = int(escolha)

            if indice < 1 or indice > len(empresas):
                raise ValueError("Selecao de empresa invalida.")

            empresa_id = empresas[indice - 1]["id"]

            perfil = session.execute(
                text("""
                    SELECT id
                    FROM public.perfil
                    WHERE LOWER(nome) = LOWER('Administrador')
                      AND empresa_id IS NULL
                    LIMIT 1
                """)
            ).first()

            if perfil:
                perfil_id = perfil.id

                session.execute(
                    text("""
                        UPDATE public.perfil
                        SET ativo = TRUE,
                            descricao = 'Administrador do SIG-Log WMS'
                        WHERE id = :perfil_id
                    """),
                    {"perfil_id": perfil_id},
                )
            else:
                perfil_id = session.execute(
                    text("""
                        INSERT INTO public.perfil
                            (nome, descricao, empresa_id, ativo)
                        VALUES
                            (
                                'Administrador',
                                'Administrador do SIG-Log WMS',
                                NULL,
                                TRUE
                            )
                        RETURNING id
                    """)
                ).scalar_one()

            session.execute(
                text("""
                    INSERT INTO public.usuario (
                        nome,
                        email,
                        senha_hash,
                        empresa_id,
                        perfil_id,
                        status
                    )
                    VALUES (
                        :nome,
                        :email,
                        :senha_hash,
                        :empresa_id,
                        :perfil_id,
                        'ATIVO'
                    )
                """),
                {
                    "nome": nome,
                    "email": email,
                    "senha_hash": senha_hash,
                    "empresa_id": empresa_id,
                    "perfil_id": perfil_id,
                },
            )

    print("\nAdministrador criado com sucesso.")
    print(f"Email cadastrado: {email}")
    print("A senha nao foi exibida nem armazenada em texto puro.")


if __name__ == "__main__":
    try:
        criar_administrador()
    except Exception as erro:
        print(f"\nNao foi possivel criar o administrador: {erro}")
        raise SystemExit(1)
