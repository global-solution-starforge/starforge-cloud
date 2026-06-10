<div align="center">

# StarForge - API de Missões Espaciais

**Plataforma de financiamento coletivo para missões espaciais**

</div>

---
## Integrantes

| Nome | RM |
|---|---|
| Anna Clara Russo Luca | RM561928 |
| Gabriel Duarte Maciel | RM565754 |
| Gustavo Tavares da Silva | RM562827 |
| Tiago Guedes da Costa | RM564731 |

> **Turma:** 2TDSPW - FIAP 2026

---

## Vídeo Demonstrativo

[![Assista no YouTube](https://img.shields.io/badge/YouTube-Demonstração-red?logo=youtube)](https://youtu.be/73NL3tB2H1o)


---

## Descrição da Solução

O **StarForge** é uma API REST desenvolvida em **Java 21 + Spring Boot 3** que simula uma plataforma de financiamento coletivo para missões espaciais. Usuários (pilotos) se cadastram, escolhem uma missão ativa, selecionam um tier de contribuição e financiam o lançamento de satélites. Ao atingir a meta, a nave vinculada à missão é desbloqueada no hangar do piloto.

A solução possui autenticação JWT, controle de acesso por roles (ADMIN / USER), documentação automática via Swagger UI e persiste dados em duas tabelas principais com relacionamentos entre si, além de tabelas auxiliares, totalizando **8 tabelas** no banco Oracle XE 21c.

---

## Arquitetura Macro


![img.png](img.png)

---

| Componente | Detalhe |
|---|---|
| **Cloud** | Microsoft Azure — Region: Canada Central |
| **Resource Group** | `rg-starforge-cloud` |
| **VM** | `vm-starforge` — Ubuntu 22.04 — Standard B2as v2 |
| **IP Público** | `20.220.146.246` |
| **Rede** | `vnet-starforge` / `subnet-app` / NSG `nsg-app` |
| **DockerHub** | `annaclrl/starforge-api:v1.0` |

---

## Pré-requisitos

- Git
- Docker Engine ≥ 24 e Docker Compose ≥ 2.20

---

## How-To: do clone à execução em nuvem

### 1. Clonar o repositório

```bash
git clone https://github.com/global-solution-starforge/starforge-java.git
cd starforge-java
```

### 2. Provisionar a infraestrutura Azure com o script de deploy

> Pule esta etapa se a VM já estiver no ar. Requer **Azure CLI** instalado e autenticado (`az login`).

```bash
# Dar permissão de execução ao script
chmod +x deploy.sh

# Provisionar Resource Group, VNet, NSG, IP público e VM na Azure
./deploy.sh
```

O script cria toda a infraestrutura em **Canada Central** e instala o Docker automaticamente na VM. Ao final, ele exibe o IP público alocado.

### 3. Conectar na VM e clonar o repositório

```bash
# Substituir pelo IP exibido ao final do deploy.sh (ou usar o IP fixo abaixo)
ssh rm561928@20.220.146.246

# Dentro da VM: clonar o repositório
git clone https://github.com/global-solution-starforge/starforge-java.git
cd starforge-java
```

### 4. Subir os containers em modo background

```bash
# Puxa as imagens mais recentes e sobe ambos os containers em background
docker compose pull
docker compose up -d
```

Aguarde o health-check do Oracle XE concluir (cerca de 60–120 s). Acompanhe com:

```bash
docker compose ps
```

Quando o status de `oracle-db-rm561928` for **healthy** e o de `starforge-app-rm561928` for **running**, a API está no ar.

### 5. Verificar logs dos containers

```bash
# Logs do banco de dados
docker logs oracle-db-rm561928

# Logs da aplicação
docker logs starforge-app-rm561928
```

### 6. Acessar a API e a documentação

| Recurso | URL |
|---|---|
| API Base | `http://20.220.146.246:8080` |
| Swagger UI | `http://20.220.146.246:8080/swagger-ui.html` |
| OpenAPI JSON | `http://20.220.146.246:8080/api-docs` |

---

## Evidências dos Containers

### Estrutura de diretórios e usuário conectado — Container da Aplicação

```bash
docker container exec -it starforge-app-rm561928 bash -c "pwd && ls -l && whoami"
```

Saída esperada:
```
/app
total 44
-rw-r--r-- 1 starforgeuser starforgeuser ... app.jar
drwxr-xr-x 2 starforgeuser starforgeuser ... logs
starforgeuser
```

### Estrutura de diretórios e usuário conectado — Container do Banco

```bash
docker container exec -it oracle-db-rm561928 bash -c "pwd && ls -l /opt/oracle && whoami"
```

---

## Evidências de Persistência — SELECT direto no Banco

### Conectar ao SQLPlus dentro do container

```bash
docker container exec -it oracle-db-rm561928 sqlplus starforge_app/StarForgeApp_2026@XEPDB1
```

### Queries de evidência

```sql
-- Listar todas as tabelas do schema
SELECT table_name FROM user_tables ORDER BY table_name;

-- Usuários cadastrados
SELECT id_usuario, nm_usuario, em_usuario, rl_usuario, stt_usuario
FROM tb_usuario;

-- Missões ativas
SELECT id_missao, nm_missao, stt_missao, vl_meta_missao
FROM tb_missao
WHERE stt_missao = 'ATIVA';

-- Contribuições com usuário e missão (JOIN)
SELECT c.id_contribuicao,
       u.nm_usuario,
       m.nm_missao,
       c.vl_contribuicao,
       c.stt_contribuicao
FROM tb_contribuicao c
JOIN tb_usuario u ON c.tb_usuario_id_usuario = u.id_usuario
JOIN tb_missao  m ON c.tb_missao_id_missao   = m.id_missao;

-- Hangar de um piloto
SELECT h.id_hangar,
       u.nm_usuario,
       n.nm_nave,
       h.status_nave_hangar
FROM tb_hangar h
JOIN tb_contribuicao c ON h.tb_contrib_id_contrib = c.id_contribuicao
JOIN tb_usuario      u ON c.tb_usuario_id_usuario  = u.id_usuario
JOIN tb_nave         n ON h.tb_nave_id_nave         = n.id_nave;
```

---

## Endpoints da API

### Autenticação

| Método | Rota | Descrição |
|---|---|---|
| `POST` | `/v1/auth/register` | Cadastrar novo piloto |
| `POST` | `/v1/auth/login` | Login — retorna JWT |

### Missões

| Método | Rota | Acesso |
|---|---|---|
| `GET` | `/v1/missoes` | Público |
| `GET` | `/v1/missoes/ativas` | Público |
| `GET` | `/v1/missoes/{id}` | Público |
| `GET` | `/v1/missoes/{id}/progresso` | Público |
| `GET` | `/v1/missoes/{id}/fases` | Público |
| `POST` | `/v1/missoes` | ADMIN |
| `PUT` | `/v1/missoes/{id}` | ADMIN |
| `DELETE` | `/v1/missoes/{id}` | ADMIN |

### Contribuições

| Método | Rota | Acesso |
|---|---|---|
| `POST` | `/v1/contribuicoes` | Autenticado |
| `GET` | `/v1/contribuicoes/usuario/{id}` | Próprio usuário / ADMIN |
| `GET` | `/v1/contribuicoes/missao/{id}` | ADMIN |
| `PUT` | `/v1/contribuicoes/{id}/status` | ADMIN |

### Hangar

| Método | Rota | Acesso |
|---|---|---|
| `GET` | `/v1/hangar/usuario/{id}` | Próprio usuário / ADMIN |
| `POST` | `/v1/hangar/desbloquear` | Autenticado |
| `DELETE` | `/v1/hangar/{id}` | Próprio usuário / ADMIN |

### Usuários

| Método | Rota | Acesso |
|---|---|---|
| `GET` | `/v1/usuarios` | ADMIN |
| `GET` | `/v1/usuarios/{id}` | Próprio usuário / ADMIN |
| `GET` | `/v1/usuarios/{id}/resumo` | Próprio usuário / ADMIN |
| `PUT` | `/v1/usuarios/{id}` | Próprio usuário / ADMIN |
| `DELETE` | `/v1/usuarios/{id}` | Próprio usuário / ADMIN |

> Demais recursos (agências, organizações, naves, tiers) seguem o mesmo padrão CRUD. Consulte o Swagger UI para a referência completa.

---

## Tabelas do Banco de Dados

| Tabela | Descrição |
|---|---|
| `TB_USUARIO` | Pilotos cadastrados |
| `TB_MISSAO` | Missões espaciais |
| `TB_NAVE` | Naves vinculadas às missões |
| `TB_HANGAR` | Acervo de naves do piloto |
| `TB_CONTRIBUICAO` | Contribuições financeiras |
| `TB_TIER` | Níveis de contribuição |
| `TB_AGENCIA` | Agências parceiras |
| `TB_ORGANIZACAO` | Organizações parceiras |
| `TB_FASE_MISSAO` | Fases de execução da missão |

**Relacionamentos principais:**

```
TB_USUARIO  ──< TB_CONTRIBUICAO >── TB_MISSAO
TB_MISSAO   ──  TB_NAVE
TB_NAVE     ──< TB_HANGAR
TB_CONTRIBUICAO ──  TB_HANGAR
TB_CONTRIBUICAO >── TB_TIER
TB_MISSAO   ──< TB_FASE_MISSAO
TB_AGENCIA  ──< TB_MISSAO
TB_ORGANIZACAO ──< TB_MISSAO
```

---

## Variáveis de Ambiente

### Container da Aplicação (`starforge-app-rm561928`)

| Variável | Descrição |
|---|---|
| `DATASOURCE_URL` | URL JDBC de conexão com o Oracle |
| `DATASOURCE_USERNAME` | Usuário do banco |
| `DATASOURCE_PASSWORD` | Senha do banco |
| `JWT_SECRET` | Segredo para assinar tokens JWT |
| `APP_PORT` | Porta de exposição da aplicação (padrão: 8080) |

### Container do Banco (`oracle-db-rm561928`)

| Variável | Descrição |
|---|---|
| `ORACLE_PASSWORD` | Senha do usuário SYS/SYSTEM |
| `APP_USER` | Usuário da aplicação a ser criado no banco |
| `APP_USER_PASSWORD` | Senha do usuário da aplicação |

---

## Detalhes dos Containers

### Container da Aplicação

| Item | Valor |
|---|---|
| **Nome** | `starforge-app-rm561928` |
| **Imagem** | `annaclrl/starforge-api:v1.0` |
| **Porta** | `8080:8080` |
| **Usuário** | `starforgeuser` (não-privilegiado) |
| **Diretório de trabalho** | `/app` |
| **Volume** | `app_logs_rm561928:/app/logs` |
| **Rede** | `starforge-network` |

### Container do Banco

| Item | Valor |
|---|---|
| **Nome** | `oracle-db-rm561928` |
| **Imagem** | `gvenzl/oracle-xe:21-slim` |
| **Porta** | `1521:1521` |
| **Volume** | `oracle_data_rm561928:/opt/oracle/oradata` |
| **Rede** | `starforge-network` |
| **Health-check** | `healthcheck.sh` a cada 10 s, até 15 tentativas |


---

