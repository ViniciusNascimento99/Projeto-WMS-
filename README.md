# Projeto-WMS-

# SIG-Log WMS — Gestão de Estoque e Centro de Distribuição

> **Squad 01** · Plataforma **SIG-Log** (Sistema de Informações Gerenciais de Logística Multimodal)  
> Disciplina: Análise de Sistemas II · Branch: `feature/docker`

---

## Sumário

1. [Sobre o projeto](#1-sobre-o-projeto)
2. [Problema e objetivo](#2-problema-e-objetivo)
3. [Escopo funcional](#3-escopo-funcional)
4. [Arquitetura do sistema](#4-arquitetura-do-sistema)
5. [Contrato da API](#5-contrato-da-api)
6. [Eventos e mensageria](#6-eventos-e-mensageria)
7. [Tecnologias](#7-tecnologias)
8. [Banco de dados](#8-banco-de-dados)
9. [Docker e ambiente de execução](#9-docker-e-ambiente-de-execução)
10. [Estrutura do repositório](#10-estrutura-do-repositório)
11. [Como executar](#11-como-executar)
12. [Testes e status do projeto](#12-testes-e-status-do-projeto)
13. [Equipe](#13-equipe)

---

## 1. Sobre o projeto

O **SIG-Log WMS (Warehouse Management System)** é o módulo responsável por gerenciar o fluxo físico de mercadorias dentro dos Centros de Distribuição (CDs) de uma grande empresa logística nacional.

Ele é um dos seis módulos da plataforma **SIG-Log**, integrando-se de forma síncrona via **APIs REST** e assíncrona via **mensageria (RabbitMQ)**:

| Módulo | Responsabilidade |
|---|---|
| **WMS & Estoque/CD** *(este repositório)* | Recebimento, conferência, endereçamento, armazenagem, picking, packing e expedição |
| Frota/Modais & Roteirização | Veículos, modais e rotas |
| Rastreamento de Cargas & Telemetria IoT | Tracking e sensores |
| Financeiro & Faturamento | Cobrança e faturamento |
| RH/Jornada & Escalonamento | Jornada e escalas |
| CRM/SAC & Portal do Cliente | Atendimento e portal do cliente |

Cada Squad é responsável pelo seu domínio (*bounded context*), comunicando-se por meio de contratos de API definidos e catálogo de eventos publicados/consumidos.

---

## 2. Problema e objetivo

**Problema:** Gerenciar o fluxo físico de mercadorias dentro dos Centros de Distribuição, cobrindo desde a entrada e conferência até a separação, embalagem e expedição.

**Objetivo:** Garantir organização, rastreabilidade, controle de saldo e histórico confiável das movimentações de estoque ao longo de todo o ciclo operacional da carga dentro do CD.

### Fluxo operacional

```text
Recebimento
     ↓
Conferência
     ↓
Endereçamento
     ↓
Armazenagem
     ↓
Picking (Separação)
     ↓
Packing (Embalagem)
     ↓
Expedição
```

---

## 3. Escopo funcional

**Principais entidades do domínio:**

`Produto` · `Carga` · `Pedido` · `Estoque` · `Localizacao` · `Endereco` · `PickingOrder` · `PackingOrder` · `Expedicao` · `MovimentacaoEstoque`

### Casos de uso

| Código | Caso de uso |
|---|---|
| `UC01` | Receber mercadoria |
| `UC02` | Conferir mercadoria |
| `UC03` | Criar endereço de armazenamento |
| `UC04` | Alocar produto |
| `UC05` | Consultar estoque |
| `UC06` | Gerar ordem de picking |
| `UC07` | Registrar separação |
| `UC08` | Embalar pedido |
| `UC09` | Expedir carga |
| `UC10` | Atualizar saldo de estoque |

### Requisitos funcionais

| Código | Descrição |
|---|---|
| `RF01` | Cadastro de produtos |
| `RF02` | Cadastro de posições |
| `RF03` | Registro de recebimento |
| `RF04` | Atualização do estoque |
| `RF05` | Endereçamento |
| `RF06` | Picking |
| `RF07` | Packing |
| `RF08` | Expedição |
| `RF09` | Consulta de estoque |
| `RF10` | Histórico de movimentações |

---

## 4. Arquitetura do sistema

O sistema segue uma arquitetura modular em camadas, inspirada nos princípios de **DDD (Domain-Driven Design)** e separação clara de responsabilidades:

```text
┌──────────────────────────────────────┐
│              FRONT-END               │
│     HTML / CSS / JS + Nginx Proxy    │
├──────────────────────────────────────┤
│                 API                  │
│           FastAPI / REST             │
├──────────────────────────────────────┤
│             APPLICATION              │
│       Serviços e casos de uso        │
├──────────────────────────────────────┤
│                DOMAIN                │
│     Entidades e regras de negócio    │
├──────────────────────────────────────┤
│            INFRASTRUCTURE            │
│    PostgreSQL 18 / RabbitMQ 3.13     │
└──────────────────────────────────────┘
```

- **Front-end:** Interface web em HTML, CSS e JavaScript servida via Nginx (com proxy reverso para a API).
- **API:** Endpoints REST implementados em FastAPI com documentação interativa (Swagger/ReDoc) e autenticação JWT.
- **Application:** Orquestração de casos de uso e serviços da aplicação.
- **Domain:** Entidades, estados e regras de negócio do domínio WMS.
- **Infrastructure:** Persistência relacional, migrações, mensageria e integrações externas.
- **Persistência:** PostgreSQL 18 sob o padrão *Database-per-Service*, isolando os dados do WMS dos demais módulos.
- **Integração síncrona:** REST API conforme [`openapi.yaml`](./openapi.yaml).
- **Integração assíncrona:** Eventos via RabbitMQ conforme [`events.schema.json`](./events.schema.json), [`events.examples.json`](./events.examples.json) e [`rabbitmq-definitions.json`](./rabbitmq-definitions.json).

---

## 5. Contrato da API

A API REST é desenvolvida em **FastAPI** com especificação **OpenAPI 3.0.3** em [`openapi.yaml`](./openapi.yaml).

- **Base URL:** `http://localhost:8001/api/v1`
- **Swagger UI:** `http://localhost:8001/docs`
- **ReDoc:** `http://localhost:8001/redoc`
- **Health Check:** `http://localhost:8001/health`
- **Autenticação:** Bearer JWT (`Authorization: Bearer SEU_TOKEN`)

### Endpoints principais

| Método | Endpoint | Descrição | Caso de uso / RF |
|---|---|---|---|
| `POST` | `/products` | Cadastrar produto | `RF01` |
| `GET` | `/products/{id}` | Consultar produto | — |
| `POST` | `/addresses` | Criar endereço de armazenamento | `UC03`, `RF02` |
| `POST` | `/receipts` | Registrar recebimento | `UC01`, `RF03` |
| `POST` | `/receipts/{id}/conference` | Conferir mercadoria | `UC02` |
| `POST` | `/allocations` | Alocar produto | `UC04`, `RF05` |
| `GET` | `/inventory` | Consultar estoque | `UC05`, `RF09` |
| `GET` | `/inventory/{product_id}` | Consultar saldo por produto | — |
| `GET` | `/inventory/{product_id}/movements` | Histórico de movimentações | `RF10` |
| `POST` | `/picking` | Gerar ordem de picking | `UC06`, `RF06` |
| `POST` | `/picking/{id}/pick` | Registrar separação | `UC07` |
| `POST` | `/packing` | Embalar pedido | `UC08`, `RF07` |
| `POST` | `/shipments` | Expedir carga | `UC09`, `RF08` |
| `GET` | `/shipments/{id}` | Consultar expedição | — |

> **Segurança:** Rotas operacionais protegidas exigem token JWT válido. Mantenha `JWT_SECRET` exclusivamente nas variáveis de ambiente do servidor (nunca no código cliente).

### Estados dos recursos

| Recurso | Estados possíveis |
|---|---|
| Recebimento | `AGUARDANDO`, `EM_CONFERENCIA`, `CONFERIDA`, `COM_DIVERGENCIA`, `ARMAZENADA` |
| Ordem de picking | `CRIADA`, `EM_SEPARACAO`, `SEPARADA`, `CANCELADA` |
| Ordem de packing | `CRIADA`, `EM_EMBALAGEM`, `EMBALADA` |
| Expedição | `PLANEJADA`, `EXPEDIDA` |
| Movimentação | `ENTRADA`, `SAIDA`, `AJUSTE` |

---

## 6. Eventos e mensageria

A comunicação assíncrona entre os serviços do SIG-Log ocorre via **RabbitMQ**, validada por **JSON Schema 2020-12** em [`events.schema.json`](./events.schema.json) e exemplos em [`events.examples.json`](./events.examples.json).

### Eventos publicados pelo WMS

| Evento | Routing key | Gatilho operacional |
|---|---|---|
| `MercadoriaRecebida` | `wms.mercadoria.recebida.v1` | Conferência concluída sem divergência |
| `ProdutoArmazenado` | `wms.produto.armazenado.v1` | Produto alocado em endereço |
| `EstoqueAtualizado` | `wms.estoque.atualizado.v1` | Saldo de estoque alterado |
| `PickingCriado` | `wms.picking.criado.v1` | Ordem de picking criada |
| `PedidoSeparado` | `wms.pedido.separado.v1` | Separação de itens registrada |
| `PedidoEmbalado` | `wms.pedido.embalado.v1` | Embalagem concluída |
| `CargaExpedida` | `wms.carga.expedida.v1` | Carga expedida do CD |

### Exemplo de payload de evento

```json
{
  "event": "CargaExpedida",
  "version": 1,
  "eventId": "7d1f9b3e-2c64-4a1d-9f10-5b0c3a8e4d21",
  "timestamp": "2026-10-12T14:30:00Z",
  "correlationId": "PED-100",
  "source": "wms",
  "shipmentId": "EXP-001",
  "orderIds": ["PED-100"],
  "destination": "Recife - PE"
}
```

### Topologia do RabbitMQ

Definida em [`rabbitmq-definitions.json`](./rabbitmq-definitions.json), com exchange de saída **`siglog.wms.events`** (`topic`):

- **Filas de saída (assinantes de outros módulos):**
  - `tracking.wms.events` (*Tracking*): `MercadoriaRecebida`, `ProdutoArmazenado`, `CargaExpedida`
  - `financeiro.wms.events` (*Financeiro*): `MercadoriaRecebida`, `EstoqueAtualizado`, `CargaExpedida`
  - `crm.wms.events` (*CRM*): `PickingCriado`, `PedidoSeparado`, `PedidoEmbalado`, `CargaExpedida`
  - `frota.wms.events` (*Frota*): `PedidoEmbalado`, `CargaExpedida`
- **Filas de entrada (consumidas pelo WMS):**
  - `wms.pedidos.inbox` ← *CRM* (`crm.pedido.criado.v1`)
  - `wms.coletas.inbox` ← *Frota* (`frota.coleta.agendada.v1`)
- **Tratamento de falhas:** Mensagens rejeitadas são direcionadas para *Dead Letter Queue* (`DLQ`).

---

## 7. Tecnologias

| Área | Tecnologia | Finalidade no projeto |
|---|---|---|
| Linguagem | Python 3.12 | Desenvolvimento do back-end e scripts |
| API REST | FastAPI | Camada de endpoints, validação e docs OpenAPI |
| Servidor ASGI | Uvicorn | Execução da aplicação FastAPI |
| Front-end | HTML5, CSS3 e JavaScript | Interface operacional web |
| Servidor web / Proxy | Nginx | Entrega do front-end e roteamento/proxy da API |
| Banco relacional | PostgreSQL 18 | Persistência transacional (`postgres:18-alpine`) |
| Migrações de schema | Alembic | Versionamento e evolução do banco de dados |
| Autenticação | PyJWT | Geração e validação de tokens JWT |
| Mensageria | RabbitMQ 3.13 | Broker de eventos e filas assíncronas |
| Contêineres | Docker | Empacotamento da API e do front-end |
| Orquestração | Docker Compose | Subida e configuração do ambiente (`docker-compose.yml` / `docker-compose.local.yml`) |
| Testes | Pytest | Suíte de testes automatizados (`requirements-dev.txt`) |

---

## 8. Banco de dados

O WMS utiliza **PostgreSQL** com chaves primárias, estrangeiras, restrições de integridade e índices, além de suporte a ambiente local via Docker e banco remoto (ex.: Neon).

### Schemas

- **`wms`:** Entidades do domínio logístico, estoque, endereçamento, recebimento e movimentações.
- **`public`:** Recursos compartilhados de cadastro, empresas, usuários e autenticação da plataforma.

### Principais tabelas do schema `wms`

| Tabela | Responsabilidade |
|---|---|
| `centro_distribuicao` | Cadastro dos Centros de Distribuição |
| `zona` | Áreas/setores internos do CD |
| `endereco` | Posições físicas de armazenagem |
| `produto` | Catálogo e especificações de produtos |
| `lote` | Controle de lotes e datas de validade |
| `carga` | Registro das cargas recebidas |
| `recebimento` | Controle de processos de recebimento |
| `recebimento_item` | Itens e quantidades por recebimento |
| `alocacao` | Alocação de itens em endereços |
| `estoque` | Saldos disponíveis e reservados |
| `movimentacao_estoque` | Auditoria de entradas, saídas e ajustes |

### Diagrama relacional simplificado

```text
CENTRO_DISTRIBUICAO
       │
       ├── ZONA
       │     └── ENDERECO
       │            └── ESTOQUE
       │                  ├── PRODUTO
       │                  └── LOTE
       │
       └── CARGA
              └── RECEBIMENTO
                     └── RECEBIMENTO_ITEM
                            ├── PRODUTO
                            ├── LOTE
                            └── ALOCACAO
                                   └── ENDERECO

MOVIMENTACAO_ESTOQUE
       └── Histórico de entradas, saídas e ajustes
```

### PostgreSQL local vs. remoto (Neon)

- **Local (Docker Compose):** Utiliza imagem `postgres:18-alpine` configurada por variáveis de ambiente:
  ```env
  POSTGRES_USER=wms
  POSTGRES_PASSWORD=wms_dev
  POSTGRES_DB=wms
  ```
- **Remoto / Exportações SQL:** O repositório mantém [`estrutura_neon.sql`](./estrutura_neon.sql) e [`estrutura_neon_atual.sql`](./estrutura_neon_atual.sql). Para apontar para um banco remoto, configure `DATABASE_URL` no ambiente.

### Migrações com Alembic

Configurado em [`alembic.ini`](./alembic.ini) com scripts em [`migrations/`](./migrations/):

```bash
# Aplicar migrações pendentes
alembic upgrade head

# Verificar revisão atual
alembic current

# Consultar histórico de revisões
alembic history
```

> **Proteção contra execução remota acidental:** Migrações em bancos remotos são bloqueadas por padrão. Para habilitar explicitamente, defina:
> ```env
> ALEMBIC_ALLOW_REMOTE=true
> DATABASE_MIGRATION_URL=sua_url_de_conexao
> ```
> Faça backup e confira o destino antes de aplicar alterações em bases remotas.

---

## 9. Docker e ambiente de execução

O ambiente completo é orquestrado via Docker Compose (`docker-compose.yml` e override local `docker-compose.local.yml`), com build da API em [`Dockerfile`](./Dockerfile), do front-end em [`frontend/Dockerfile`](./frontend/Dockerfile) + [`frontend/nginx.conf`](./frontend/nginx.conf), e notas detalhadas em [`INTEGRACAO-DOCKER.md`](./INTEGRACAO-DOCKER.md).

Serviços provisionados:
1. **API FastAPI** (`http://localhost:8001`)
2. **Front-end via Nginx** (`http://localhost:8080`)
3. **PostgreSQL 18** (`localhost:5432`)
4. **RabbitMQ 3.13 + Management** (`http://localhost:15672`) e carga automática das definições de filas/exchanges (`rabbitmq-definitions.json`)

---

## 10. Estrutura do repositório

```text
Projeto-WMS-/
│
├── .github/
│   └── workflows/                 # Pipelines e automações do GitHub Actions
│
├── docs/                          # Documentação complementar do projeto
│
├── frontend/
│   ├── Dockerfile                 # Build da imagem do front-end
│   └── nginx.conf                 # Configuração do Nginx e proxy da API
│
├── migrations/                    # Scripts de migração do Alembic
│
├── src/
│   ├── api/                       # Rotas, schemas HTTP e controladores
│   ├── application/               # Casos de uso e serviços de aplicação
│   ├── config/                    # Configurações de ambiente e segurança (JWT)
│   ├── domain/                    # Entidades, enums de estado e regras de negócio
│   └── infrastructure/            # Repositórios, persistência (PostgreSQL) e mensageria
│
├── tests/                         # Testes automatizados (Pytest)
│
├── .env.example                   # Modelo de variáveis de ambiente
├── Dockerfile                     # Build da imagem da API FastAPI
├── docker-compose.yml             # Orquestração principal dos serviços
├── docker-compose.local.yml       # Sobrescritas para desenvolvimento local
├── alembic.ini                    # Configuração do Alembic
├── criar_admin.py                 # Script auxiliar para criação de usuário admin
├── estrutura_neon.sql             # Dump/estrutura SQL inicial
├── estrutura_neon_atual.sql       # Dump/estrutura SQL atualizada
├── events.examples.json           # Exemplos de payloads de eventos
├── events.schema.json             # JSON Schema (2020-12) dos eventos
├── INTEGRACAO-DOCKER.md           # Guia de integração Docker / front-end
├── main.py                        # Entrypoint da aplicação FastAPI
├── openapi.yaml                   # Especificação OpenAPI 3.0.3
├── rabbitmq-definitions.json      # Definições de exchanges, filas, bindings e DLQ
├── requirements.txt               # Dependências de produção/execução
├── requirements-dev.txt           # Dependências de desenvolvimento e testes
└── README.md                      # Documentação principal
```

---

## 11. Como executar

### Pré-requisitos

- Git
- Python 3.12
- Docker Desktop e Docker Compose
- Navegador web atualizado

### 1. Clonar o repositório

```bash
git clone https://github.com/ViniciusNascimento99/Projeto-WMS-.git
cd Projeto-WMS-
```

### 2. Configurar variáveis de ambiente

```bash
# Linux / macOS
cp .env.example .env

# Windows PowerShell
Copy-Item .env.example .env
```

Defina um `JWT_SECRET` forte no seu `.env` e **nunca** versione credenciais ou arquivos `.env` no GitHub.

### 3. Validar e subir os serviços com Docker Compose

```bash
# Validar sintaxe/configuração do compose
docker compose config --quiet

# Buildar imagens e iniciar os contêineres em segundo plano
docker compose up -d --build
```

### 4. Acompanhar status e logs

```bash
docker compose ps
docker compose logs -f
```

### 5. Endereços de acesso

| Serviço | URL / Endereço |
|---|---|
| Front-end (Web) | `http://localhost:8080` |
| API REST | `http://localhost:8001` |
| Swagger UI | `http://localhost:8001/docs` |
| ReDoc | `http://localhost:8001/redoc` |
| Health Check | `http://localhost:8001/health` |
| RabbitMQ Management | `http://localhost:15672` |
| PostgreSQL | `localhost:5432` |

### Comandos úteis do ciclo Docker

```bash
docker compose down              # Parar e remover contêineres
docker compose restart           # Reiniciar serviços
docker compose up -d --build     # Reconstruir imagens e subir
docker compose logs -f api       # Acompanhar logs apenas da API
docker compose down -v           # ATENÇÃO: remove volumes e apaga dados locais do BD/RabbitMQ
```

---

## 12. Testes e status do projeto

### Executando os testes automatizados

```bash
pip install -r requirements-dev.txt
pytest
```

### Status atual

- [x] Contrato OpenAPI (`openapi.yaml`) e API REST em FastAPI
- [x] Arquitetura em camadas/DDD em `src/`
- [x] Front-end web (HTML/CSS/JS) integrado à API via Nginx
- [x] Ambiente containerizado com Docker e Docker Compose (`INTEGRACAO-DOCKER.md`)
- [x] Integração com PostgreSQL 18, schemas (`wms` / `public`) e dumps SQL (`estrutura_neon*.sql`)
- [x] Versionamento de schema com Alembic (`alembic.ini` e `migrations/`)
- [x] Autenticação JWT e script auxiliar (`criar_admin.py`)
- [x] Mensageria com RabbitMQ 3.13, `events.schema.json`, `events.examples.json` e `rabbitmq-definitions.json`
- [x] Base de testes automatizados com Pytest
- [ ] Ampliação da cobertura de testes automatizados
- [ ] Integração ponta a ponta com todos os demais módulos SIG-Log
- [ ] Ampliação da observabilidade
- [ ] Relatório ATAM
- [ ] Release `v1.0.0`

---

## 13. Equipe

Repositório: [@ViniciusNascimento99](https://github.com/ViniciusNascimento99)

| Integrante |
|---|
| Vinicius Taiguara |
| José Victor |
| José Jackson |

---

Projeto acadêmico desenvolvido na disciplina de **Análise de Sistemas II**.
