# LocalAI Stack — Migration to V2 (Rowboat Coworker)

## Context

This is a personal home AI stack running on:

- **Hardware:** RTX 3060 Ti | Windows 11 Pro | Docker WSL2
- **Repo:** `mortada7-11/LocalAI` (private)

---

## Current Stack (V1 — to be archived)

The following files are V1 and must be archived, **NOT deleted**:

| V1 File | Archive Path |
|---------|-------------|
| `docker-compose.yml` | `archive/v1/docker-compose.yml` |
| `.env.example` | `archive/v1/.env.example` |
| `init.sql` | `archive/v1/init.sql` |
| `mcpo/config.json` | `archive/v1/mcpo/config.json` |

Add `archive/v1/README.md` with the following note:

> "V1 stack — Open WebUI + MCPO + pgvector. Archived on migration to V2 (Rowboat)."

---

## V2 Goals

Replace Open WebUI with Rowboat as the primary AI coworker interface.

- Rowboat uses **Owl Alpha** (OpenRouter, free) as primary model
- **Ollama** is the fallback LLM + primary for embeddings and lightonocr
- **mcpo is dropped entirely** — Rowboat speaks native MCP/SSE
- All other services are kept unchanged

---

## Services Decision

### ✅ Keep (unchanged)

| Service | Role | Port |
|---------|------|------|
| `ollama` | GPU model runtime, embeddings, lightonocr | 11434 |
| `postgres` | pgvector/pgvector:pg16, used by n8n and hobby projects | 5432 |
| `pgadmin` | DB management UI | 5433 |
| `n8n` | Workflow automation, uses postgres + qdrant | 5678 |
| `qdrant` | Vector store, used by n8n workflows | 6333 / 6334 |

### ❌ Remove

| Service | Reason |
|---------|--------|
| `open-webui` | Replaced by Rowboat |
| `mcpo` | Was only proxying `duckduckgo-mcp-server` for Open WebUI — no longer needed |

### ➕ Add (Rowboat V2)

| Service | Role | Port |
|---------|------|------|
| `rowboat` | Main coworker web UI — replaces open-webui | 3000 |
| `rowboat-agents` | Background agent runtime (email, calendar, cron tasks) | internal |
| `rowboat-copilot` | Natural language → multi-agent workflow builder | internal |
| `mongodb` | Rowboat's internal store (workflow versions, chat history, embeddings) | internal |

---

## Model Routing

| Role | Model | Provider |
|------|-------|----------|
| Primary LLM | `openrouter/owl-alpha` | OpenRouter (free, 1M context) |
| Fallback LLM | Ollama | `http://ollama:11434` |
| Embeddings | Ollama (`nomic-embed-text` or `mxbai-embed-large`) | `http://ollama:11434` |
| lightonocr | Ollama vision model (`llava` or `minicpm-v`) | `http://ollama:11434` |

---

## MCP Tools (Rowboat native MCP — replaces mcpo)

Register the following MCP servers directly in Rowboat's MCP config (native SSE, no mcpo proxy):

```json
{
  "mcpServers": {
    "web-search": {
      "command": "uvx",
      "args": ["duckduckgo-mcp-server"]
    }
    // TODO: Gmail MCP server
    // TODO: Google Calendar MCP server
    // TODO: GitHub MCP server
  }
}
```

---

## Files to Create

### `docker-compose.yml` (V2)

Add the following header comment:

```yaml
# ============================================================
#  LOCAL AI STACK V2 — RTX 3060 Ti | Windows 11 Pro | Docker WSL2
#  Coworker: Rowboat (Owl Alpha primary, Ollama fallback)
#  Services: Ollama, Rowboat, MongoDB, PostgreSQL, pgvector,
#            Qdrant, PGAdmin, n8n
# ============================================================
```

**Rules:**

- Keep all existing service configs for `ollama`, `postgres`, `qdrant`, `pgadmin`, `n8n` **exactly as-is** — same env vars, ports, volumes, healthchecks, and network
- For Rowboat services, follow the official docker-compose from: https://docs.rowboatlabs.com/hosted_setup/
- Add `OPENROUTER_API_KEY` to Rowboat's environment for Owl Alpha
- Add `mongodb` service using `mongo:7` image with named volume `mongodb_data`

### `.env.example` (V2)

**Keep from V1:**

```env
POSTGRES_USER=ai_user
POSTGRES_PASSWORD=change_me_strong_password
POSTGRES_DB=ai_db

PGADMIN_EMAIL=admin@local.ai
PGADMIN_PASSWORD=change_me_pgadmin_password

N8N_USER=admin
N8N_PASSWORD=change_me_n8n_password
```

**Remove from V1:**

```env
WEBUI_SECRET_KEY=...   # ❌ open-webui gone
HF_TOKEN=...           # ❌ no longer needed
```

**Add for V2:**

```env
# OpenRouter — Owl Alpha (free)
OPENROUTER_API_KEY=your_openrouter_api_key_here

# Rowboat
ROWBOAT_SECRET_KEY=change_me_32char_secret_key

# MongoDB (Rowboat internal store)
MONGO_INITDB_ROOT_USERNAME=rowboat
MONGO_INITDB_ROOT_PASSWORD=change_me_mongo_password
```

### `init.sql` (V2)

Keep existing content exactly. Add the following comment at the top:

```sql
-- V2: unchanged from V1
```

### `README.md` (V2 — root)

Update the root README to document the V2 stack. Include:

- ASCII diagram of all services and their ports
- Model routing table (Owl Alpha primary, Ollama fallback/embeddings)
- Quick start instructions (`docker compose up -d`)
- Link to `archive/v1/` for V1 reference

---

## Hard Constraints

| Constraint | Detail |
|------------|--------|
| **Preserve all V1 volume names** | `ollama_data`, `postgres_data`, `qdrant_data`, `pgadmin_data`, `n8n_data` — do NOT rename, existing data must survive |
| **New volumes** | Add `mongodb_data`, `rowboat_data` |
| **Network** | All services stay on `ai_network` bridge |
| **Port 3000** | Rowboat web UI must be on port 3000 — same as old open-webui, so existing bookmarks and mobile shortcuts still work |
| **GPU passthrough** | WSL2 nvidia driver reservation stays on `ollama` only |
| **n8n DB config** | Do NOT touch n8n's `DB_POSTGRESDB_*` env vars — depends on `postgres` service name and `n8n_db` database |
