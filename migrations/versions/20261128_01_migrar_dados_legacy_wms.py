
"""Migra os dados antigos para a estrutura operacional do SIG-Log WMS."""

from alembic import op

revision = "20261128_01"
down_revision = "0321a027572b"
branch_labels = None
depends_on = None


def upgrade() -> None:
    # Cria ou localiza a empresa de desenvolvimento.
    op.execute("""
        DO $$
        DECLARE
            v_empresa_id uuid;
        BEGIN
            SELECT id
              INTO v_empresa_id
              FROM public.empresa
             WHERE cnpj = '00000000000000';

            IF v_empresa_id IS NULL THEN
                INSERT INTO public.empresa (
                    razao_social,
                    nome_fantasia,
                    cnpj,
                    email,
                    status
                )
                VALUES (
                    'WMS - Ambiente de Desenvolvimento',
                    'WMS',
                    '00000000000000',
                    'wms-dev@localhost.invalid',
                    'ATIVA'
                )
                RETURNING id INTO v_empresa_id;
            END IF;

            -- Centro de distribuição padrão.
            INSERT INTO wms.centro_distribuicao (
                empresa_id,
                codigo,
                nome
            )
            VALUES (
                v_empresa_id,
                'CD-WMS-01',
                'Centro de Distribuição WMS'
            )
            ON CONFLICT (empresa_id, codigo) DO NOTHING;

            -- Zona padrão para os endereços existentes.
            INSERT INTO wms.zona (
                empresa_id,
                cd_id,
                codigo,
                nome,
                tipo
            )
            SELECT
                v_empresa_id,
                cd.id,
                'ZONA-GERAL',
                'Zona Geral de Armazenagem',
                'ARMAZENAGEM'
            FROM wms.centro_distribuicao cd
            WHERE cd.empresa_id = v_empresa_id
              AND cd.codigo = 'CD-WMS-01'
            ON CONFLICT (cd_id, codigo) DO NOTHING;
        END
        $$;
    """)

    # Migra os produtos preservando seus UUIDs.
    op.execute("""
        INSERT INTO wms.produto (
            id,
            empresa_id,
            sku,
            descricao,
            unidade,
            ativo
        )
        SELECT
            p.id::uuid,
            e.id,
            p.sku,
            p.description,
            p.unit,
            true
        FROM public.products p
        CROSS JOIN public.empresa e
        WHERE e.cnpj = '00000000000000'
        ON CONFLICT (id) DO NOTHING;
    """)

    # Migra os endereços preservando seus códigos.
    # O UUID é gerado pela própria estrutura nova.
    op.execute("""
        INSERT INTO wms.endereco (
            empresa_id,
            cd_id,
            zona_id,
            codigo,
            corredor,
            prateleira,
            nivel,
            capacidade,
            ativo
        )
        SELECT
            empresa.id,
            cd.id,
            zona.id,
            antigo.code,
            antigo.aisle,
            antigo.shelf,
            antigo.level,
            antigo.capacity,
            COALESCE(antigo.active, true)
        FROM public.addresses antigo
        CROSS JOIN public.empresa empresa
        JOIN wms.centro_distribuicao cd
          ON cd.empresa_id = empresa.id
         AND cd.codigo = 'CD-WMS-01'
        JOIN wms.zona zona
          ON zona.cd_id = cd.id
         AND zona.codigo = 'ZONA-GERAL'
        WHERE empresa.cnpj = '00000000000000'
        ON CONFLICT (cd_id, codigo) DO NOTHING;
    """)


def downgrade() -> None:
    raise RuntimeError(
        "Downgrade bloqueado para preservar os dados migrados do SIG-Log."
    )
