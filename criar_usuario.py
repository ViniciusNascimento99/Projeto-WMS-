"""Cria um usuário em uma empresa que JÁ existe (por exemplo, um colega da equipe).

Uso (na pasta do projeto, com DATABASE_URL definida):
    python criar_usuario.py

Diferente do criar_admin.py, este script NÃO cria empresa nova: o usuário entra
na mesma empresa de um usuário que já existe e já pode fazer login.
"""
import os
import sys
from getpass import getpass

import psycopg
from pwdlib import PasswordHash

database_url = os.getenv("DATABASE_URL")
if not database_url:
    raise SystemExit("Configure DATABASE_URL antes de executar o script.")

email_existente = input("E-mail de um usuário que já existe na empresa: ").strip().lower()

with psycopg.connect(database_url) as conn:
    empresa = conn.execute(
        """SELECT e.id, e.razao_social, e.status
             FROM public.usuario u
             JOIN public.empresa e ON e.id = u.empresa_id
            WHERE LOWER(u.email) = %s""",
        (email_existente,),
    ).fetchone()

    if empresa is None:
        raise SystemExit("Nenhum usuário encontrado com esse e-mail.")

    empresa_id, razao_social, status_empresa = empresa
    print(f"Empresa: {razao_social} (status: {status_empresa})")
    if status_empresa != "ATIVA":
        print("Atenção: enquanto a empresa não estiver ATIVA, ninguém consegue entrar.")

    perfis = conn.execute(
        """SELECT id, nome FROM public.perfil
            WHERE ativo AND (empresa_id IS NULL OR empresa_id = %s)
            ORDER BY nome""",
        (empresa_id,),
    ).fetchall()
    if not perfis:
        raise SystemExit("Não há perfil cadastrado. Cadastre a empresa primeiro.")

    print("Perfis disponíveis:")
    for numero, (_, nome_perfil) in enumerate(perfis, start=1):
        print(f"  {numero}. {nome_perfil}")
    escolha = input("Número do perfil [1]: ").strip() or "1"
    if not escolha.isdigit() or not 1 <= int(escolha) <= len(perfis):
        raise SystemExit("Perfil inválido.")
    perfil_id, nome_perfil = perfis[int(escolha) - 1]

    nome = input("Nome do novo usuário: ").strip()
    email = input("E-mail do novo usuário: ").strip().lower()
    senha = getpass("Senha (mín. 8 caracteres): ")
    confirmacao = getpass("Repita a senha: ")

    if not nome:
        raise SystemExit("O nome é obrigatório.")
    if "@" not in email:
        raise SystemExit("E-mail inválido.")
    if len(senha) < 8:
        raise SystemExit("A senha deve ter pelo menos 8 caracteres.")
    if senha != confirmacao:
        raise SystemExit("As senhas não conferem.")

    senha_hash = PasswordHash.recommended().hash(senha)

    try:
        conn.execute(
            """INSERT INTO public.usuario (nome, email, senha_hash, empresa_id, perfil_id)
               VALUES (%s, %s, %s, %s, %s)""",
            (nome, email, senha_hash, empresa_id, perfil_id),
        )
    except psycopg.errors.UniqueViolation:
        raise SystemExit("Este e-mail já está cadastrado.") from None

print(f"Usuário criado com o perfil {nome_perfil}.")
print("Ele já pode entrar no sistema com esse e-mail e a senha informada.")
