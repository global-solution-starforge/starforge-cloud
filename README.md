# StarForge — Backend Server

> **Global Solution 2026 · FIAP · DevOps Tools & Cloud Computing**

API REST para gerenciamento de missões espaciais com sistema de crowdfunding. Pilotos se cadastram, contribuem financeiramente em missões divididas em tiers e desbloqueiam naves virtualmente.

---

## Membros da Equipe

| Nome | RM |
|------|----|
| Anna Clara Russo Luca | RM561928 |

---

## Arquitetura da Solução

```
┌─────────────────────────────────────────────────────────────┐
│                        Cloud VM                              │
│                                                             │
│  ┌─────────────────────────────────────────────────────┐   │
│  │            Docker Network: starforge-net             │   │
│  │                                                     │   │
│  │   ┌──────────────────┐      ┌──────────────────┐   │   │
│  │   │  app-rm561928    │      │  db-rm561928     │   │   │
│  │   │  Spring Boot 3.4 │─────▶│  Oracle Free 23c │   │   │
│  │   │  Java 21         │ JDBC │  Porta: 1521     │   │   │
│  │   │  Porta: 8080     │      │  Volume nomeado  │   │   │
│  │   │  User: starforge │      │  oracle-data-... │   │   │
│  │   └──────────────────┘      └──────────────────┘   │   │
│  └─────────────────────────────────────────────────────┘   │
│                                                             │
└─────────────────────────────────────────────────────────────┘
         ▲                               ▲
    :8080 (HTTP API)              :1521 (Oracle SQL)
    Cliente / Swagger UI          DBeaver / SQL Client
```

### Diagrama de Componentes

```mermaid
graph TB
    subgraph Cloud["☁️ Cloud VM (Azure/AWS/GCP)"]
        subgraph Net["Docker Network: starforge-net"]
            App["app-rm561928\nSpring Boot 3.4.5 / Java 21\nUsuário: starforge\nWorkdir: /app/starforge\n🔌 :8080"]
            DB["db-rm561928\nOracle Free 23c\nVolume: oracle-data-rm561928\n🔌 :1521"]
            App -- "JDBC (internal)" --> DB
        end
        Vol[("oracle-data-rm561928\n(volume nomeado)")]
        DB --> Vol
    end
    Client["🌐 Cliente / Swagger UI"] -- "HTTP :8080" --> App
    DBA["🛠️ DBeaver / SQL*Plus"] -- ":1521" --> DB
```

### Modelo de Dados (mínimo 2 tabelas com relacionamento)

O projeto possui **9 tabelas** com relacionamentos entre si. As principais:

```
TB_USUARIO ──(1:N)──▶ TB_CONTRIBUICAO ──(N:1)──▶ TB_MISSAO
TB_MISSAO  ──(1:N)──▶ TB_FASE_MISSAO
TB_MISSAO  ──(1:1)──▶ TB_NAVE ──(1:N)──▶ TB_HANGAR
TB_TIER    ──(1:N)──▶ TB_CONTRIBUICAO
TB_AGENCIA ──(1:N)──▶ TB_MISSAO
TB_ORGANIZACAO ──(1:N)──▶ TB_MISSAO
```

---

## Tecnologias

| Camada | Tecnologia |
|--------|-----------|
| Linguagem | Java 21 |
| Framework | Spring Boot 3.4.5 |
| Segurança | Spring Security + JWT (Auth0) |
| Persistência | JPA / Hibernate + Oracle JDBC |
| Banco de Dados | Oracle Free 23c (container) |
| Build | Gradle 8 |
| Container | Docker + Docker Compose |
| Documentação API | Swagger / OpenAPI 3 |

---

## Pré-requisitos

- [Git](https://git-scm.com/)
- [Docker](https://docs.docker.com/get-docker/) 24+
- [Docker Compose](https://docs.docker.com/compose/) v2 (já incluído no Docker Desktop)
- Mínimo **4 GB de RAM** disponível para os containers

---

## How To — Do Clone à Execução em Nuvem

### 1. Provisionar a VM na Nuvem

> Exemplo usando **Azure** (VM Ubuntu 22.04 LTS). Funciona igual em AWS EC2, GCP Compute Engine ou Oracle Cloud.

```bash
# Criar grupo de recursos e VM (via Azure CLI)
az group create --name rg-starforge --location brazilsouth

az vm create \
  --resource-group rg-starforge \
  --name vm-starforge \
  --image Ubuntu2204 \
  --size Standard_B2s \
  --admin-username azureuser \
  --generate-ssh-keys

# Abrir as portas necessárias
az vm open-port --resource-group rg-starforge --name vm-starforge --port 8080 --priority 100
az vm open-port --resource-group rg-starforge --name vm-starforge --port 1521 --priority 200
```

### 2. Instalar Docker na VM

```bash
# Conectar na VM via SSH
ssh azureuser@<IP_PUBLICO_DA_VM>

# Instalar Docker
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
newgrp docker

# Verificar instalação
docker --version
docker compose version
```

### 3. Clonar o Repositório

```bash
git clone https://github.com/<seu-usuario>/starforge-backend.git
cd starforge-backend
```

### 4. Configurar Variáveis de Ambiente

```bash
cp .env.example .env
# Edite o .env se quiser alterar senhas (os valores padrão já funcionam)
nano .env
```

Conteúdo do `.env`:
```env
ORACLE_PASSWORD=StarForge@2026
DB_USER=starforge
DB_PASSWORD=StarForge@2026
JWT_SECRET=starforge-jwt-secret-key-muito-segura-2026-gs-fiap
```

### 5. Subir os Containers (modo background)

```bash
docker compose up -d --build
```

> **Atenção:** na primeira execução o Oracle Free leva **3–5 minutos** para inicializar e criar os schemas. Aguarde o container ficar `healthy` antes de acessar a aplicação.

Acompanhar a inicialização:
```bash
docker compose ps        # ver status dos containers
docker compose logs -f   # ver logs em tempo real (Ctrl+C para sair)
```

### 6. Verificar Status dos Containers

```bash
# Listar containers em execução
docker ps

# Deve mostrar:
# app-rm561928   Up X minutes
# db-rm561928    Up X minutes (healthy)
```

### 7. Testar a Aplicação

**Swagger UI:**
```
http://<IP_PUBLICO_DA_VM>:8080/swagger-ui.html
```

**Health check via curl:**
```bash
curl http://localhost:8080/v1/tiers
```

**Criar usuário e autenticar:**
```bash
# Registrar
curl -X POST http://localhost:8080/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{"nome":"Piloto Teste","email":"piloto@starforge.com","senha":"Senha@123","role":"USER"}'

# Login
curl -X POST http://localhost:8080/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"piloto@starforge.com","senha":"Senha@123"}'
```

---

## Evidências Exigidas pelo Avaliador

### Exibir logs de ambos os containers

```bash
docker logs app-rm561928
docker logs db-rm561928
```

### Acessar o container da aplicação

```bash
docker container exec -it app-rm561928 sh

# Dentro do container:
whoami          # → starforge
pwd             # → /app/starforge
ls -la          # → lista arquivos no diretório de trabalho
```

### Acessar o container do banco de dados

```bash
docker container exec -it db-rm561928 bash

# Dentro do container:
whoami          # → oracle
pwd             # → /home/oracle
ls -la          # → estrutura do diretório

# Conectar no SQL*Plus e verificar dados
sqlplus starforge/StarForge@2026@FREEPDB1
```

### Verificar persistência com SELECT

No SQL*Plus (dentro do container `db-rm561928`):

```sql
-- Listar tabelas criadas pelo Hibernate
SELECT table_name FROM user_tables ORDER BY table_name;

-- Verificar dados persistidos
SELECT * FROM TB_USUARIO;
SELECT * FROM TB_MISSAO;
SELECT * FROM TB_TIER;
SELECT * FROM TB_CONTRIBUICAO;

-- Relacionamento: contribuições com usuário e missão
SELECT c.id_contribuicao, u.email, m.nome AS missao, c.valor, c.status
FROM TB_CONTRIBUICAO c
JOIN TB_USUARIO u ON c.id_usuario = u.id_usuario
JOIN TB_MISSAO m ON c.id_missao = m.id_missao;
```

---

## Parar os Containers

```bash
docker compose down          # para e remove containers (volume preservado)
docker compose down -v       # para, remove containers E volume (limpa dados)
```

---

## Estrutura do Repositório

```
.
├── src/                        # Código-fonte Java
│   └── main/
│       ├── java/com/starforge/
│       │   ├── controller/     # Endpoints REST
│       │   ├── service/        # Lógica de negócio
│       │   ├── database/       # Models + Repositories
│       │   ├── dto/            # Request/Response DTOs
│       │   └── security/       # JWT + Spring Security
│       └── resources/
│           └── application.properties
├── Dockerfile                  # Imagem personalizada da aplicação
├── docker-compose.yml          # Orquestração dos containers
├── .env.example                # Template de variáveis de ambiente
├── build.gradle                # Configuração do build Gradle
└── README.md                   # Este arquivo
```

---

## Variáveis de Ambiente

### Container da Aplicação (`app-rm561928`)

| Variável | Descrição | Padrão |
|----------|-----------|--------|
| `DATASOURCE_URL` | URL JDBC do Oracle | `jdbc:oracle:thin:@//db-rm561928:1521/FREEPDB1` |
| `DATASOURCE_USERNAME` | Usuário do banco | `starforge` |
| `DATASOURCE_PASSWORD` | Senha do banco | `StarForge@2026` |
| `JWT_SECRET` | Chave para assinar tokens JWT | `starforge-jwt-secret-...` |
| `SERVER_PORT` | Porta do servidor HTTP | `8080` |
| `JAVA_OPTS` | Opções da JVM | `-Xmx512m -Xms256m` |

### Container do Banco (`db-rm561928`)

| Variável | Descrição | Padrão |
|----------|-----------|--------|
| `ORACLE_PASSWORD` | Senha SYS/SYSTEM | `StarForge@2026` |
| `APP_USER` | Usuário da aplicação | `starforge` |
| `APP_USER_PASSWORD` | Senha do usuário da aplicação | `StarForge@2026` |

---

## Endpoints da API

| Método | Endpoint | Descrição | Auth |
|--------|----------|-----------|------|
| POST | `/v1/auth/register` | Cadastrar piloto | Público |
| POST | `/v1/auth/login` | Login (retorna JWT) | Público |
| GET | `/v1/missoes` | Listar missões | JWT |
| POST | `/v1/missoes` | Criar missão | ADMIN |
| PUT | `/v1/missoes/{id}` | Atualizar missão | ADMIN |
| DELETE | `/v1/missoes/{id}` | Deletar missão | ADMIN |
| GET | `/v1/usuarios/{id}` | Buscar piloto | JWT |
| POST | `/v1/contribuicoes` | Fazer contribuição | JWT |
| GET | `/v1/tiers` | Listar tiers | JWT |
| GET | `/swagger-ui.html` | Documentação API | Público |
