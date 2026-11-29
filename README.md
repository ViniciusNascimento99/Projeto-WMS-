# SIG-Log WMS — Gestão de Estoque e Centro de Distribuição

> **Squad 01** · Plataforma SIG-Log (Sistema de Informações Gerenciais de Logística Multimodal)  
> **Disciplina:** Análise de Sistemas II

## Sumário

1. [Sobre o projeto](#1-sobre-o-projeto)
2. [Problema e objetivo](#2-problema-e-objetivo)
3. [Funcionalidades do sistema](#3-funcionalidades-do-sistema)
4. [Arquitetura da aplicação](#4-arquitetura-da-aplicação)
5. [Banco de dados](#5-banco-de-dados)
6. [API e comunicação](#6-api-e-comunicação)
7. [Mensageria e eventos](#7-mensageria-e-eventos)
8. [Tecnologias utilizadas](#8-tecnologias-utilizadas)
9. [Estrutura do repositório](#9-estrutura-do-repositório)
10. [Como executar o projeto](#10-como-executar-o-projeto)
11. [Testes e validações](#11-testes-e-validações)
12. [Roadmap](#12-roadmap)

---

## 1. Sobre o projeto

O **SIG-Log WMS** é um sistema de gerenciamento de armazéns (Warehouse Management System) desenvolvido para controlar e organizar as operações logísticas realizadas dentro de Centros de Distribuição (CDs).

O sistema faz parte da plataforma SIG-Log, composta por seis módulos independentes que se comunicam por meio de APIs REST e mensageria.

| Módulo | Responsabilidade |
|---|---|
| WMS & Estoque/CD | Recebimento, armazenagem, controle de estoque e expedição |
| Frota/Modais & Roteirização | Gerenciamento de veículos, modais e rotas |
| Rastreamento de Cargas | Rastreamento e telemetria IoT |
| Financeiro & Faturamento | Cobranças e operações financeiras |
| RH/Jornada | Controle de jornadas e escalas |
| CRM/SAC | Atendimento e relacionamento com clientes |

Este repositório é responsável pelo módulo WMS, concentrando as operações relacionadas ao armazenamento e à movimentação de mercadorias.

Cada módulo possui seu próprio domínio e responsabilidade, permitindo integração sem comprometer a independência dos serviços.

## 2. Problema e objetivo

O gerenciamento de mercadorias em grandes Centros de Distribuição exige controle preciso sobre entradas, armazenamento, movimentações e saídas de produtos.

A ausência de um sistema centralizado pode ocasionar divergências de estoque, dificuldades de rastreabilidade, falhas operacionais e atrasos nos processos logísticos.

O SIG-Log WMS foi desenvolvido para solucionar esses problemas, oferecendo uma estrutura centralizada para controlar o fluxo de mercadorias.

### Fluxo operacional

```text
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
Separação (Picking)
    |
    v
Embalagem (Packing)
    |
    v
Expedição
```

## 3. Funcionalidades do sistema

O sistema reúne funcionalidades para gerenciamento dos produtos, usuários, estoque e operações logísticas.

### 3.1. Gerenciamento de produtos

- Cadastro de produtos.
- Consulta de produtos cadastrados.
- Atualização de informações.
- Controle de identificação por SKU.
- Controle de unidades de medida.
- Gerenciamento da situação dos produtos.

### 3.2. Gerenciamento de estoque

- Consulta dos produtos disponíveis.
- Controle de quantidades armazenadas.
- Consulta de saldos por localização.
- Registro de entradas e saídas.
- Controle de lotes de produtos.
- Histórico de movimentações.
- Rastreabilidade das operações realizadas.

### 3.3. Recebimento de mercadorias

Responsável pelo registro de entrada de produtos no Centro de Distribuição.

- Registro de recebimentos.
- Identificação dos produtos recebidos.
- Controle de quantidades.
- Registro de documentos de referência.
- Geração de registros de entrada no estoque.

### 3.4. Armazenagem e endereçamento

Permite organizar os produtos dentro do Centro de Distribuição.

- Gerenciamento de localizações.
- Identificação dos endereços de armazenamento.
- Alocação de produtos.
- Controle de localização dos itens.
- Consulta de produtos armazenados.

### 3.5. Movimentações e expedição

Responsável pelo controle das movimentações internas e saídas de mercadorias.

- Transferência de produtos entre localizações.
- Registro de movimentações.
- Controle de saídas.
- Atualização dos saldos.
- Histórico das operações realizadas.
- Aplicação da regra FIFO no consumo dos lotes.

### 3.6. Autenticação e gerenciamento de usuários

- Autenticação de usuários.
- Controle de acesso por JWT.
- Gerenciamento de usuários.
- Controle de perfis e permissões.
- Ativação e desativação de usuários.
- Proteção das operações conforme o nível de acesso.

### 3.7. Auditoria

O sistema possui mecanismos de registro das operações administrativas e alterações realizadas, permitindo maior rastreabilidade e controle das atividades.

---

## 4. Arquitetura da aplicação

O projeto utiliza uma arquitetura organizada em camadas, separando responsabilidades entre apresentação, aplicação, domínio e infraestrutura.

Essa organização facilita a manutenção, evolução e integração dos componentes.

### 4.1. Camadas da aplicação

```text
+--------------------------------------+
|           FRONTEND                   |
|       HTML / CSS / JavaScript        |
+------------------+-------------------+
                   |
                   v
+--------------------------------------+
|              API                     |
|             FastAPI                  |
+------------------+-------------------+
                   |
                   v
+--------------------------------------+
|          APPLICATION                 |
|       Regras de aplicação            |
+------------------+-------------------+
                   |
                   v
+--------------------------------------+
|             DOMAIN                   |
|       Entidades e regras             |
+------------------+-------------------+
                   |
                   v
+--------------------------------------+
|          INFRASTRUCTURE              |
| PostgreSQL / RabbitMQ / Integrações  |
+--------------------------------------+
```

### 4.2. Backend

O backend é desenvolvido em Python utilizando FastAPI.

É responsável por:

- Processamento das requisições.
- Aplicação das regras de negócio.
- Validação dos dados recebidos.
- Autenticação e autorização.
- Comunicação com o banco de dados.
- Publicação e integração de eventos.
- Disponibilização dos serviços por meio de endpoints REST.

### 4.3. Frontend

O frontend é responsável pela interface de interação com o usuário.

Desenvolvido utilizando HTML, CSS e JavaScript, permite acessar as funcionalidades disponibilizadas pela API.

A comunicação acontece por meio de requisições HTTP, permitindo consultar e executar operações no sistema.

### 4.4. Infraestrutura

A infraestrutura utiliza Docker Compose para organizar e executar os serviços necessários ao funcionamento da aplicação.

Os principais componentes são:

- API: processamento das operações.
- Frontend: interface do sistema.
- PostgreSQL: persistência dos dados.
- RabbitMQ: comunicação assíncrona entre serviços.
- RabbitMQ Setup: configuração automática das filas e exchanges.

---

## 5. Banco de dados

O projeto utiliza PostgreSQL como sistema de gerenciamento de banco de dados relacional.

Também foi realizada a integração com o **Neon**, permitindo utilizar uma instância PostgreSQL hospedada na nuvem.

### 5.1. Organização dos schemas

A estrutura utiliza separação por schemas, incluindo:

- `wms`: organização dos dados relacionados ao domínio WMS.
- `public`: estrutura complementar do banco de dados.

### 5.2. Principais entidades

A estrutura contempla os seguintes conjuntos de informações:

| Entidade | Responsabilidade |
|---|---|
| Produtos | Cadastro e identificação dos produtos |
| Estoque | Controle de quantidades disponíveis |
| Lotes | Controle de entradas e datas dos produtos |
| Recebimentos | Registro de entrada de mercadorias |
| Localizações | Endereços de armazenamento |
| Movimentações | Histórico de entradas, saídas e transferências |
| Empresas | Cadastro das empresas relacionadas ao sistema |
| Usuários | Gerenciamento de contas de acesso |
| Perfis | Controle de permissões dos usuários |

### 5.3. Migrations

O projeto utiliza Alembic para gerenciamento das migrations do banco de dados.

Esse mecanismo permite versionar alterações na estrutura, controlar atualizações e manter a evolução do banco organizada.

Os arquivos SQL também são utilizados como referência para a estrutura e configuração do banco.

---

## 6. API e comunicação

A comunicação entre o frontend e o backend acontece por meio de uma API REST desenvolvida com FastAPI.

### 6.1. Endereço da API

Durante a execução local:

```text
http://localhost:8001
```

A documentação interativa disponibilizada pelo FastAPI pode ser acessada em:

```text
http://localhost:8001/docs
```

### 6.2. Autenticação

O sistema utiliza JWT (JSON Web Token) para autenticação e controle de acesso.

Após a autenticação, o token é utilizado nas requisições que exigem autorização.

```http
Authorization: Bearer <token>
```

O controle de permissões impede que usuários executem operações incompatíveis com seus respectivos perfis.

### 6.3. Comunicação entre componentes

O fluxo básico de comunicação acontece da seguinte maneira:

1. O usuário realiza uma operação pelo frontend.
2. O frontend envia uma requisição HTTP.
3. A API recebe e valida os dados.
4. As regras de negócio são executadas.
5. O banco de dados é consultado ou atualizado.
6. Quando necessário, eventos são publicados no RabbitMQ.
7. O resultado é retornado ao frontend.

---

## 7. Mensageria e eventos

O projeto utiliza RabbitMQ para comunicação assíncrona entre os módulos da plataforma SIG-Log.

Essa integração permite que diferentes serviços recebam informações sobre acontecimentos relevantes no WMS sem depender de uma comunicação direta durante toda a operação.

### 7.1. Eventos do sistema

O catálogo de eventos contempla:

| Evento | Descrição |
|---|---|
| `MercadoriaRecebida` | Registro de recebimento de mercadorias |
| `ProdutoArmazenado` | Produto alocado em um endereço |
| `EstoqueAtualizado` | Alteração do saldo de estoque |
| `PickingCriado` | Criação de uma ordem de separação |
| `PedidoSeparado` | Conclusão da separação dos produtos |
| `PedidoEmbalado` | Conclusão do processo de embalagem |
| `CargaExpedida` | Registro da saída de uma carga |

### 7.2. Estrutura do RabbitMQ

O projeto possui configuração de exchanges, filas, bindings e Dead Letter Queues (DLQ).

O exchange principal de publicação é:

```text
siglog.wms.events
```

As filas permitem encaminhar os eventos para os módulos responsáveis pelo processamento.

| Fila | Módulo consumidor |
|---|---|
| `tracking.wms.events` | Rastreamento |
| `financeiro.wms.events` | Financeiro |
| `crm.wms.events` | CRM |
| `frota.wms.events` | Frota |

O WMS também possui filas para recebimento de mensagens provenientes de outros módulos:

- `wms.pedidos.inbox`
- `wms.coletas.inbox`

As mensagens rejeitadas são direcionadas para as respectivas filas de mensagens não processadas, por meio da estrutura DLQ.

### 7.3. Configuração automática

Durante a inicialização do ambiente Docker, o serviço `rabbitmq-setup` importa automaticamente as definições de exchanges, filas e bindings utilizando o arquivo:

```text
rabbitmq-definitions.json
```

---

## 8. Tecnologias utilizadas

| Tecnologia | Aplicação |
|---|---|
| Python | Linguagem principal do backend |
| FastAPI | Desenvolvimento da API REST |
| HTML5 | Estrutura do frontend |
| CSS3 | Estilização da interface |
| JavaScript | Interatividade e comunicação com a API |
| PostgreSQL | Banco de dados relacional |
| Neon | Hospedagem do PostgreSQL |
| Alembic | Versionamento das migrations |
| RabbitMQ | Mensageria e integração assíncrona |
| Docker | Containerização dos serviços |
| Docker Compose | Orquestração do ambiente |
| JWT | Autenticação e autorização |
| Pytest | Testes automatizados |
| Git e GitHub | Versionamento e colaboração |

---

## 9. Estrutura do repositório

A organização do projeto está dividida entre backend, frontend, documentação, infraestrutura e testes.

```text
Projeto-WMS-/
│
├── .github/
│   └── workflows/
│
├── alembic/
│   └── migrations/
│
├── docs/
│   └── documentação do projeto
│
├── frontend/
│   ├── arquivos HTML
│   ├── arquivos CSS
│   └── arquivos JavaScript
│
├── migrations/
│
├── src/
│   ├── domain/
│   ├── application/
│   ├── infrastructure/
│   ├── api/
│   └── config/
│
├── tests/
│   ├── unit/
│   ├── integration/
│   └── contract/
│
├── Dockerfile
├── docker-compose.yml
├── docker-compose.local.yml
├── .env.example
├── alembic.ini
├── criar_admin.py
├── estrutura_neon.sql
├── estrutura_neon_atual.sql
├── events.examples.json
├── events.schema.json
├── openapi.yaml
├── rabbitmq-definitions.json
├── requirements.txt
├── requirements-dev.txt
└── README.md
```

---

## 10. Como executar o projeto

A execução local utiliza Docker e Docker Compose para inicializar os serviços necessários.

### 10.1. Pré-requisitos

Antes de iniciar, é necessário possuir:

- Git.
- Docker Desktop.
- Docker Compose.
- Acesso ao repositório.

### 10.2. Clonando o repositório

```bash
git clone https://github.com/ViniciusNascimento99/Projeto-WMS-.git

cd Projeto-WMS-
```

### 10.3. Configurando as variáveis de ambiente

Utilize o arquivo `.env.example` como referência para criar seu arquivo `.env`.

Configure as informações necessárias para:

- Banco de dados PostgreSQL.
- Conexão com RabbitMQ.
- Chave de autenticação JWT.

Não compartilhe credenciais ou informações sensíveis no repositório.

### 10.4. Inicializando os serviços

Com o Docker Desktop em execução, utilize:

```bash
docker compose up --build
```

Esse comando realiza a construção das imagens e inicializa os serviços definidos no Docker Compose.

### 10.5. Serviços e portas

| Serviço | Endereço |
|---|---|
| Frontend | http://localhost:8080 |
| API | http://localhost:8001 |
| Documentação da API | http://localhost:8001/docs |
| RabbitMQ Management | http://localhost:15672 |
| PostgreSQL | localhost:5432 |

### 10.6. Encerrando os serviços

Para interromper os containers:

```bash
docker compose down
```

Para interromper e remover também os volumes persistentes:

```bash
docker compose down -v
```

**Atenção:** o segundo comando remove os volumes e pode apagar os dados armazenados localmente no PostgreSQL e RabbitMQ.

---

## 11. Testes e validações

O projeto possui estrutura destinada à realização de testes e validações dos componentes da aplicação.

O Pytest é utilizado como ferramenta de testes automatizados.

A organização contempla:

| Categoria | Objetivo |
|---|---|
| Unitários | Validar componentes e regras individualmente |
| Integração | Verificar a comunicação entre os componentes |
| Contrato | Validar contratos e estruturas de comunicação |

Também fazem parte do projeto os arquivos de definição e exemplos de eventos, utilizados para validar a estrutura das mensagens trocadas entre os módulos.

Para executar os testes automatizados:

```bash
pytest
```

---

## 12. Roadmap

O roadmap apresenta a evolução do SIG-Log WMS, destacando as funcionalidades já desenvolvidas e os próximos objetivos de melhoria.

### Concluído

- [x] Estrutura inicial do projeto.
- [x] Organização da arquitetura da aplicação.
- [x] Desenvolvimento da API com FastAPI.
- [x] Desenvolvimento da interface frontend.
- [x] Integração entre frontend e backend.
- [x] Integração com PostgreSQL.
- [x] Integração com banco de dados Neon.
- [x] Organização dos schemas do banco de dados.
- [x] Versionamento de estrutura com Alembic.
- [x] Implementação da autenticação JWT.
- [x] Implementação do controle de acesso.
- [x] Integração com RabbitMQ.
- [x] Configuração de exchanges e filas.
- [x] Estrutura de eventos para integração entre módulos.
- [x] Containerização da aplicação com Docker.
- [x] Orquestração dos serviços com Docker Compose.
- [x] Organização da documentação técnica.

### Melhorias futuras

- [ ] Ampliar a cobertura de testes automatizados.
- [ ] Aprimorar o tratamento de erros e monitoramento.
- [ ] Evoluir os mecanismos de observabilidade.
- [ ] Implementar métricas e acompanhamento de desempenho.
- [ ] Aprimorar a integração com os demais módulos da plataforma SIG-Log.
- [ ] Evoluir os processos de picking, packing e expedição.
- [ ] Realizar testes de carga e desempenho.
- [ ] Preparar a aplicação para implantação em ambiente de produção.

---

**SIG-Log WMS — Sistema de Gestão de Estoque e Centro de Distribuição.**
