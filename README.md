# Projeto-WMS-

# SIG-Log WMS — Gestão de Estoque e Centro de Distribuição

> **Squad 01** · Plataforma **SIG-Log** (Sistema de Informações Gerenciais de Logística Multimodal)
>
> Disciplina: Análise de Sistemas II

## Sumário

 1. [Sobre o projeto](#1-sobre-o-projeto)

 2. [Problema e objetivo](#2-problema-e-objetivo)

 3. [Escopo funcional](#3-escopo-funcional)

 4. [Arquitetura da aplicação](#4-arquitetura-da-aplicação)

 5. [Contrato e endpoints da API](#5-contrato-e-endpoints-da-api)

 6. [Banco de dados e persistência](#6-banco-de-dados-e-persistência)

 7. [Eventos e mensageria](#7-eventos-e-mensageria)

 8. [Frontend](#8-frontend)

 9. [Tecnologias utilizadas](#9-tecnologias-utilizadas)

10. [Estrutura do repositório](#10-estrutura-do-repositório)

11. [Como executar](#11-como-executar)

12. [Testes e integração contínua](#12-testes-e-integração-contínua)

13. [Status e roadmap](#13-status-e-roadmap)

14. [Equipe](#14-equipe)

## 1. Sobre o projeto

O **SIG-Log WMS** é o módulo responsável pelo gerenciamento do fluxo físico de mercadorias dentro dos Centros de Distribuição (CDs) de uma empresa logística.

O sistema faz parte da plataforma SIG-Log, composta por seis módulos independentes que se comunicam por meio de APIs REST e mensageria.

| Módulo | Responsabilidade | 
| ----- | ----- | 
| WMS & Estoque/CD (este repositório) | Recebimento, armazenagem, estoque, picking, packing e expedição | 
| Frota/Modais & Roteirização | Gerenciamento de veículos, modais e rotas | 
| Rastreamento de Cargas & Telemetria IoT | Rastreamento e monitoramento de cargas | 
| Financeiro & Faturamento | Cobranças e operações financeiras | 
| RH/Jornada & Escalonamento | Controle de jornadas e escalas | 
| CRM/SAC & Portal do Cliente | Atendimento e relacionamento com clientes | 

Cada módulo possui seu próprio domínio e responsabilidade (*Bounded Context*), permitindo a integração entre os serviços sem comprometer sua independência.

Este repositório concentra o desenvolvimento do módulo WMS, responsável por controlar as operações de armazenamento e movimentação de mercadorias.

## 2. Problema e objetivo

O gerenciamento de mercadorias em grandes Centros de Distribuição exige controle preciso sobre entradas, armazenamento, movimentações internas e saídas de produtos.

A ausência de um sistema centralizado pode ocasionar divergências de estoque, dificuldades de rastreabilidade, falhas operacionais e atrasos nos processos logísticos.

O objetivo do SIG-Log WMS é centralizar essas operações, permitindo acompanhar o fluxo de mercadorias desde seu recebimento até sua expedição.

### Fluxo operacional

```
Recebimento
    |
    v
Conferência
    |
    v
Endereçamento
    |
    v
Armazenagem
    |
    v
Controle de Estoque
    |
    v
Picking (Separação)
    |
    v
Packing (Embalagem)
    |
    v
Expedição

```

## 3. Escopo funcional

O sistema contempla funcionalidades para gerenciamento de produtos, recebimento de mercadorias, controle de estoque e operações logísticas.

### 3.1. Gerenciamento de produtos

* Cadastro de produtos.

* Identificação por SKU.

* Consulta de produtos cadastrados.

* Controle de descrição e unidade de medida.

* Verificação de duplicidade de SKU.

* Associação dos produtos à empresa responsável.

### 3.2. Recebimento e conferência

* Registro de recebimento de mercadorias.

* Identificação da carga e nota fiscal.

* Registro dos produtos e quantidades esperadas.

* Conferência das quantidades recebidas.

* Identificação de divergências.

* Atualização do estoque após conferência sem divergências.

### 3.3. Armazenagem e endereçamento

* Criação de endereços de armazenamento.

* Identificação por código de localização.

* Organização por corredor, prateleira e nível.

* Definição de capacidade.

* Alocação de produtos em endereços.

* Atualização dos saldos de estoque.

### 3.4. Controle de estoque

* Consulta geral do estoque.

* Consulta por endereço.

* Consulta de saldo por produto.

* Paginação dos resultados.

* Histórico de movimentações.

* Registro de entradas, saídas e ajustes.

### 3.5. Picking (separação)

* Criação de ordens de picking.

* Identificação dos pedidos.

* Reserva de quantidades disponíveis.

* Distribuição dos produtos conforme os endereços.

* Registro da separação dos itens.

* Controle do estado da ordem de separação.

### 3.6. Packing (embalagem)

* Criação de ordens de embalagem.

* Identificação do pedido.

* Registro da quantidade de volumes.

* Controle do status da embalagem.

### 3.7. Expedição

* Registro de expedição de cargas.

* Associação dos pedidos à carga.

* Identificação do destino.

* Consulta de expedições registradas.

* Controle do status da expedição.

### 3.8. Autenticação e gerenciamento de acesso

* Cadastro inicial de empresa e administrador.

* Autenticação por e-mail e senha.

* Geração e validação de tokens JWT.

* Verificação do status da empresa e do usuário.

* Autenticação de integrações por API Key.

* Associação das operações ao contexto da empresa.

## 4. Arquitetura da aplicação

O projeto utiliza uma arquitetura organizada em camadas, separando as responsabilidades da aplicação.

A estrutura segue conceitos de Domain-Driven Design (DDD), organizando regras de negócio, casos de uso, interfaces e infraestrutura.

### 4.1. Organização em camadas

```
+------------------------------------------+
|                API LAYER                 |
|         FastAPI / REST / Controllers     |
+------------------------------------------+
                     |
                     v
+------------------------------------------+
|            APPLICATION LAYER             |
|             Services / Use Cases         |
+------------------------------------------+
                     |
                     v
+------------------------------------------+
|                  DOMAIN                  |
|          Entities / Rules / Events       |
+------------------------------------------+
                     |
                     v
+------------------------------------------+
|              INFRASTRUCTURE              |
|        PostgreSQL / Storage / Events      |
+------------------------------------------+

```

### 4.2. API e Backend

O backend é desenvolvido em Python utilizando FastAPI.

Sua responsabilidade inclui:

* Receber e processar requisições HTTP.

* Validar dados recebidos.

* Executar os casos de uso do WMS.

* Aplicar as regras de negócio.

* Controlar autenticação e autorização.

* Gerenciar o acesso aos repositórios.

* Padronizar respostas e erros da aplicação.

A aplicação possui separação entre rotas, serviços, entidades de domínio, configurações e infraestrutura.

### 4.3. Application Layer

A camada de aplicação concentra os casos de uso do sistema, organizados no serviço `WmsService`.

É responsável por coordenar as operações de:

* Cadastro de produtos.

* Criação de endereços.

* Recebimento e conferência.

* Armazenagem e movimentação.

* Consulta de estoque.

* Picking e packing.

* Expedição.

* Publicação de eventos.

### 4.4. Domain Layer

A camada de domínio concentra as entidades e regras relacionadas ao funcionamento do WMS.

Entre os principais componentes estão:

* Produtos.

* Endereços.

* Recebimentos.

* Ordens de picking.

* Ordens de packing.

* Expedições.

* Estoque e movimentações.

* Eventos de domínio.

* Tratamento de erros de negócio.

### 4.5. Infrastructure Layer

A infraestrutura concentra os mecanismos de persistência, integração e comunicação utilizados pela aplicação.

Atualmente, contempla:

* Integração com PostgreSQL.

* Repositório de produtos.

* Armazenamento em memória para operações ainda não migradas.

* Estrutura de publicação de eventos em memória.

* Configuração de integração com RabbitMQ.

A integração completa da persistência e da publicação de eventos ainda faz parte da evolução da arquitetura.

## 5. Contrato e endpoints da API

A API é desenvolvida com FastAPI e possui contrato OpenAPI, documentando as operações disponibilizadas pelo sistema.

### 5.1. Endereços de acesso

Durante a execução local:

```
API: http://localhost:8001
Base URL: http://localhost:8001/api/v1
Documentação: http://localhost:8001/docs
Health Check: http://localhost:8001/health

```

### 5.2. Endpoints de autenticação

| Método | Endpoint | Descrição | 
| ----- | ----- | ----- | 
| GET | `/auth/status` | Verificar necessidade de cadastro inicial | 
| POST | `/auth/registrar` | Registrar empresa e administrador | 
| POST | `/auth/login` | Autenticar usuário e gerar JWT | 

### 5.3. Endpoints operacionais

As rotas operacionais exigem autenticação.

| Método | Endpoint | Descrição | 
| ----- | ----- | ----- | 
| POST | `/products` | Cadastrar produto | 
| GET | `/products/{id}` | Consultar produto | 
| POST | `/addresses` | Criar endereço | 
| POST | `/receipts` | Registrar recebimento | 
| POST | `/receipts/{id}/conference` | Conferir mercadoria | 
| POST | `/allocations` | Alocar produto | 
| GET | `/inventory` | Consultar estoque | 
| GET | `/inventory/{product_id}` | Consultar estoque por produto | 
| GET | `/inventory/{product_id}/movements` | Consultar movimentações | 
| POST | `/picking` | Criar ordem de picking | 
| POST | `/picking/{id}/pick` | Registrar separação | 
| POST | `/packing` | Criar ordem de packing | 
| POST | `/shipments` | Registrar expedição | 
| GET | `/shipments/{id}` | Consultar expedição | 

As rotas operacionais são disponibilizadas sob o prefixo `/api/v1`.

### 5.4. Autenticação

A aplicação utiliza JWT com algoritmo HS256.

Após realizar o login, o cliente recebe um token que deve ser enviado nas requisições protegidas:

```
Authorization: Bearer <token>

```

Também existe suporte à autenticação de integrações por API Key, vinculada a uma empresa por meio das variáveis de ambiente.

### 5.5. Tratamento de erros

As respostas de erro seguem uma estrutura padronizada, contendo código e mensagem.

Exemplo:

```
{
  "code": "VALIDATION_ERROR",
  "message": "Descrição do erro"
}

```

A API possui tratamento específico para erros de domínio, validações de requisição e erros HTTP.

## 6. Banco de dados e persistência

O projeto utiliza PostgreSQL como banco de dados relacional.

A configuração local utiliza PostgreSQL 18, executado por meio de container Docker.

### 6.1. Organização dos dados

O banco utiliza separação por schemas, incluindo:

* `public`: informações de empresas, usuários e perfis.

* `wms`: informações relacionadas às operações do módulo WMS.

### 6.2. Principais estruturas

| Estrutura | Responsabilidade | 
| ----- | ----- | 
| Empresa | Cadastro e identificação das empresas | 
| Usuário | Informações e autenticação dos usuários | 
| Perfil | Perfis de acesso | 
| Produto | Cadastro e identificação dos produtos | 
| Estoque | Controle de quantidades armazenadas | 
| Endereço | Localização dos produtos | 
| Recebimento | Registro de entrada de mercadorias | 
| Movimentação | Histórico de alterações no estoque | 

### 6.3. Migrations

O projeto possui configuração do Alembic para versionamento e gerenciamento das alterações na estrutura do banco.

Também possui arquivos SQL utilizados como referência para a estrutura do banco:

* `estrutura_neon.sql`

* `estrutura_neon_atual.sql`

### 6.4. Estado atual da persistência

A integração com PostgreSQL já está implementada para operações de produtos, incluindo cadastro e consulta.

Entretanto, as demais operações do domínio ainda utilizam armazenamento em memória.

Portanto, a persistência completa das operações logísticas ainda é uma etapa de evolução do projeto.

## 7. Eventos e mensageria

O SIG-Log utiliza RabbitMQ como infraestrutura planejada e configurada para comunicação assíncrona entre os módulos da plataforma.

A estrutura de mensageria está definida por meio de arquivos de configuração e contratos de eventos.

### 7.1. Eventos do WMS

Os eventos representam acontecimentos importantes durante as operações logísticas.

| Evento | Descrição | 
| ----- | ----- | 
| `MercadoriaRecebida` | Mercadoria recebida e conferida sem divergências | 
| `ProdutoArmazenado` | Produto alocado em um endereço | 
| `EstoqueAtualizado` | Alteração do saldo de estoque | 
| `PickingCriado` | Criação de uma ordem de separação | 
| `PedidoSeparado` | Conclusão da separação | 
| `PedidoEmbalado` | Conclusão da embalagem | 
| `CargaExpedida` | Saída de uma carga do Centro de Distribuição | 

Os contratos seguem o arquivo `events.schema.json`, enquanto exemplos de mensagens estão disponíveis em `events.examples.json`.

Os eventos possuem campos comuns de identificação e rastreabilidade, como:

* `event`

* `version`

* `eventId`

* `timestamp`

* `correlationId`

* `source`

### 7.2. Topologia do RabbitMQ

A configuração está definida no arquivo `rabbitmq-definitions.json`.

O exchange principal de publicação é:

```
siglog.wms.events

```

O sistema possui exchanges do tipo topic e direct, filas duráveis do tipo quorum, bindings e Dead Letter Queues.

### 7.3. Filas de integração

| Fila | Módulo responsável | 
| ----- | ----- | 
| `tracking.wms.events` | Rastreamento | 
| `financeiro.wms.events` | Financeiro | 
| `crm.wms.events` | CRM | 
| `frota.wms.events` | Frota | 
| `wms.pedidos.inbox` | Recebimento de eventos do CRM | 
| `wms.coletas.inbox` | Recebimento de eventos da Frota | 

### 7.4. Dead Letter Queues

As filas possuem configuração de Dead Letter Exchange (DLX), permitindo encaminhar mensagens rejeitadas ou não processadas para filas específicas de tratamento.

O exchange utilizado é:

```
siglog.wms.dlx

```

### 7.5. Configuração automática

O serviço `rabbitmq-setup` é responsável por importar automaticamente a topologia definida no arquivo `rabbitmq-definitions.json`.

A configuração acontece durante a inicialização do ambiente Docker, após a disponibilidade do RabbitMQ.

**Estado atual:** a infraestrutura e os contratos de mensageria estão configurados, mas a aplicação ainda utiliza um publicador de eventos em memória. A publicação efetiva pelo broker e o consumo das filas precisam ser integrados.

## 8. Frontend

O frontend é uma aplicação web desenvolvida com HTML, CSS e JavaScript.

Sua função é disponibilizar uma interface para interação com as operações do WMS.

### 8.1. Interface de autenticação

A aplicação possui:

* Tela de login.

* Autenticação por e-mail e senha.

* Tela de primeiro acesso.

* Cadastro de empresa e administrador.

* Validação de campos.

### 8.2. Áreas operacionais

A interface apresenta as seguintes áreas de navegação:

* Visão geral.

* Estoque.

* Recebimento.

* Armazenagem.

* Pedidos e separação.

* Expedição.

* Produtos.

### 8.3. Integração com a API

A comunicação entre frontend e backend ocorre por meio de requisições HTTP.

O Nginx é utilizado para servir os arquivos estáticos e encaminhar requisições iniciadas em `/api/` para a API dentro da rede Docker.

A aplicação utiliza o token de autenticação para acessar as rotas protegidas.

As funcionalidades dependem dos endpoints efetivamente disponibilizados pela API, não sendo simuladas como operações reais quando não existe implementação correspondente.

## 9. Tecnologias utilizadas

| Tecnologia | Aplicação | 
| ----- | ----- | 
| Python 3.12 | Linguagem principal do backend | 
| FastAPI | Desenvolvimento da API REST | 
| Uvicorn | Servidor ASGI | 
| HTML5 | Estrutura do frontend | 
| CSS3 | Estilização da interface | 
| JavaScript | Interatividade e comunicação com a API | 
| PostgreSQL 18 | Banco de dados relacional | 
| psycopg | Conexão com PostgreSQL | 
| SQLAlchemy | Tecnologia de persistência e mapeamento relacional | 
| Alembic | Gerenciamento de migrations | 
| PyJWT | Autenticação baseada em tokens | 
| pwdlib / Argon2 | Hash e verificação de senhas | 
| RabbitMQ 3.13 | Infraestrutura de mensageria | 
| Docker | Containerização | 
| Docker Compose | Orquestração dos serviços | 
| Nginx | Servidor do frontend e proxy reverso | 
| Pytest | Testes automatizados | 
| GitHub Actions | Integração contínua | 
| Git e GitHub | Versionamento e colaboração | 

## 10. Estrutura do repositório

O repositório está organizado em diretórios responsáveis pela aplicação, infraestrutura, interface, testes e documentação.

```
Projeto-WMS-/
│
├── .github/
│   └── workflows/
│       └── ci.yml
│
├── alembic/
│   └── migrations/
│
├── docs/
│
├── frontend/
│   ├── Dockerfile
│   ├── nginx.conf
│   ├── index.html
│   ├── styles.css
│   └── app.js
│
├── migrations/
│
├── src/
│   ├── api/
│   ├── application/
│   ├── config/
│   ├── domain/
│   └── infrastructure/
│       └── postgres/
│
├── tests/
│   ├── unit/
│   ├── integration/
│   └── contract/
│
├── .dockerignore
├── .env.example
├── .gitignore
├── Dockerfile
├── INTEGRACAO-DOCKER.md
├── Makefile
├── README.md
├── alembic.ini
├── criar_admin.py
├── docker-compose.local.yml
├── docker-compose.yml
├── estrutura_neon.sql
├── estrutura_neon_atual.sql
├── events.examples.json
├── events.schema.json
├── main.py
├── openapi.yaml
├── pytest.ini
├── rabbitmq-definitions.json
├── requirements-dev.txt
└── requirements.txt

```

## 11. Como executar

A aplicação utiliza Docker Compose para inicializar os serviços necessários ao ambiente local.

### 11.1. Pré-requisitos

* Git.

* Docker Desktop.

* Docker Compose.

* Python 3.12 (para execução e testes fora dos containers).

### 11.2. Clonando o repositório

```
git clone https://github.com/ViniciusNascimento99/Projeto-WMS-.git

cd Projeto-WMS-

```

### 11.3. Configurando as variáveis de ambiente

O repositório disponibiliza o arquivo `.env.example` com as variáveis utilizadas no ambiente local.

Crie uma cópia:

```
cp .env.example .env

```

No Windows PowerShell:

```
Copy-Item .env.example .env

```

As principais variáveis são:

| Variável | Descrição | 
| ----- | ----- | 
| `POSTGRES_USER` | Usuário do PostgreSQL | 
| `POSTGRES_PASSWORD` | Senha do PostgreSQL | 
| `POSTGRES_DB` | Banco de dados | 
| `RABBITMQ_USER` | Usuário do RabbitMQ | 
| `RABBITMQ_PASSWORD` | Senha do RabbitMQ | 
| `JWT_SECRET` | Segredo utilizado na assinatura dos tokens | 
| `INTEGRATION_API_KEY` | Chave de autenticação de integrações | 
| `INTEGRATION_EMPRESA_ID` | Empresa associada à integração | 

Os valores padrão do arquivo de exemplo são destinados exclusivamente ao desenvolvimento local.

### 11.4. Validando a configuração

Antes de inicializar os serviços:

```
docker compose config --quiet

```

### 11.5. Inicializando a aplicação

Execute:

```
docker compose up -d --build

```

O Docker Compose inicializa:

* API.

* Frontend.

* PostgreSQL.

* RabbitMQ.

* RabbitMQ Setup.

O serviço de configuração do RabbitMQ importa automaticamente as definições de exchanges, filas e bindings.

### 11.6. Endereços de acesso

| Serviço | Endereço | 
| ----- | ----- | 
| Frontend | http://localhost:8080 | 
| API | http://localhost:8001 | 
| Documentação FastAPI | http://localhost:8001/docs | 
| Health Check | http://localhost:8001/health | 
| RabbitMQ Management | http://localhost:15672 | 
| PostgreSQL | localhost:5432 | 

### 11.7. Visualizando os logs

Para acompanhar todos os serviços:

```
docker compose logs -f

```

Para acompanhar somente a API:

```
docker compose logs -f api

```

Para acompanhar o RabbitMQ:

```
docker compose logs -f rabbitmq

```

### 11.8. Encerrando a aplicação

Para interromper os containers:

```
docker compose down

```

Para interromper e remover também os volumes:

```
docker compose down -v

```

**Atenção:** a remoção dos volumes pode apagar os dados persistidos localmente no PostgreSQL e RabbitMQ.

## 12. Testes e integração contínua

O projeto utiliza Pytest para execução dos testes automatizados.

A configuração está definida no arquivo `pytest.ini`, que identifica o diretório de testes e configura o caminho de importação da aplicação.

### 12.1. Executando os testes

Com as dependências de desenvolvimento instaladas:

```
pip install -r requirements.txt
pip install -r requirements-dev.txt

```

Execute:

```
python -m pytest -v

```

### 12.2. Organização dos testes

| Categoria | Objetivo | 
| ----- | ----- | 
| Unitários | Validar componentes e regras de negócio individualmente | 
| Integração | Verificar a comunicação entre os componentes | 
| Contrato | Validar os contratos e estruturas de comunicação | 

### 12.3. GitHub Actions

O projeto possui pipeline de integração contínua configurado em:

```
.github/workflows/ci.yml

```

O workflow é executado em eventos de push e pull request nas branches configuradas.

As etapas incluem:

1. Checkout do repositório.

2. Configuração do Python 3.12.

3. Instalação das dependências.

4. Instalação das dependências de desenvolvimento.

5. Execução dos testes automatizados com Pytest.

## 13. Status e roadmap

O roadmap apresenta a evolução do SIG-Log WMS, separando os componentes já desenvolvidos das etapas que ainda precisam ser concluídas.

### Concluído

* [x] Definição do escopo funcional do WMS.

* [x] Organização da arquitetura em camadas.

* [x] Estruturação dos domínios e casos de uso.

* [x] Desenvolvimento da API com FastAPI.

* [x] Implementação das rotas operacionais.

* [x] Implementação do cadastro e consulta de produtos.

* [x] Implementação de recebimento e conferência.

* [x] Implementação de endereçamento e alocação.

* [x] Implementação de consultas de estoque.

* [x] Implementação de histórico de movimentações.

* [x] Implementação de picking e packing.

* [x] Implementação de expedição.

* [x] Implementação de autenticação JWT.

* [x] Cadastro inicial de empresa e administrador.

* [x] Autenticação de integrações por API Key.

* [x] Desenvolvimento da interface frontend.

* [x] Integração do frontend com a API.

* [x] Configuração do PostgreSQL.

* [x] Implementação do repositório PostgreSQL para produtos.

* [x] Configuração do Alembic.

* [x] Definição dos contratos OpenAPI.

* [x] Definição do schema e exemplos de eventos.

* [x] Configuração da topologia do RabbitMQ.

* [x] Configuração automática de exchanges e filas.

* [x] Containerização com Docker.

* [x] Orquestração com Docker Compose.

* [x] Configuração de integração contínua com GitHub Actions.

### Em andamento e melhorias futuras

* [ ] Migrar a persistência das demais operações para PostgreSQL.

* [ ] Implementar o publicador de eventos integrado ao RabbitMQ.

* [ ] Implementar o consumo das filas de entrada do WMS.

* [ ] Completar a integração entre os módulos da plataforma SIG-Log.

* [ ] Ampliar e consolidar os testes unitários, de integração e de contrato.

* [ ] Aprimorar o controle transacional das operações de estoque.

* [ ] Evoluir os mecanismos de auditoria e rastreabilidade.

* [ ] Implementar monitoramento e observabilidade.

* [ ] Realizar testes de carga e desempenho.

* [ ] Aprimorar a segurança e a preparação para produção.

* [ ] Finalizar a documentação técnica e os relatórios de arquitetura.

* [ ] Preparar a release estável 1.0.0.

## 14. Equipe

Repositório: [Projeto-WMS-](https://github.com/ViniciusNascimento99/Projeto-WMS-) · [@ViniciusNascimento99](https://github.com/ViniciusNascimento99)

| Integrante | 
| ----- | 
| Vinicius Taiguara | 
| José Victor | 
| José Jackson | 

**SIG-Log WMS — Gestão de Estoque e Centro de Distribuição.**

Projeto acadêmico desenvolvido pela Squad 01 para a disciplina de Análise de Sistemas II.
