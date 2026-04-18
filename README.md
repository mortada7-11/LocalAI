# Local AI Stack — Setup Guide
## Windows 11 Pro + Docker Desktop + RTX 3060 Ti

### Prerequisites

1. Install Docker Desktop for Windows with WSL2 backend enabled
   - Enable "Use the WSL 2 based engine" in Docker Desktop settings
   - Enable "WSL Integration" for your Ubuntu WSL2 distro

2. Install latest NVIDIA drivers for Windows (not inside WSL)
   - NVIDIA driver >= 530 recommended for CUDA support in Docker

3. Verify GPU is visible in Docker:
   docker run --rm --gpus all nvidia/cuda:12.0-base-ubuntu22.04 nvidia-smi

---

### Project Structure

local-ai/
├── docker-compose.yml
├── .env                  ← your secrets (edit before running)
└── init.sql              ← postgres init script

---

### First Run

1. Edit .env with your own passwords
2. Start the stack:
   docker compose up -d

3. Pull your first model (do this once Ollama is running):
   docker exec -it ollama ollama pull llama3.1:8b

4. Check all services are healthy:
   docker compose ps

---

### Service URLs

| Service      | URL                        |
|--------------|----------------------------|
| Open WebUI   | http://localhost:3000      |
| Ollama API   | http://localhost:11434     |
| Qdrant API   | http://localhost:6333      |
| PGAdmin      | http://localhost:5433      |
| n8n          | http://localhost:5678      |
| PostgreSQL   | http://localhost:5432      |

---

### Recommended Models for RTX 3060 Ti (8GB VRAM)

Run these inside the ollama container:

  docker exec -it ollama ollama pull llama3.1:8b       # General chat
  docker exec -it ollama ollama pull qwen2.5:7b        # Multilingual / reasoning
  docker exec -it ollama ollama pull mistral:7b        # Fast, lightweight
  docker exec -it ollama ollama pull gemma2:9b         # Strong reasoning (tight fit)
  docker exec -it ollama ollama pull nomic-embed-text  # Embeddings for RAG

---

### Stopping the Stack

  docker compose down              # Stop only
  docker compose down -v           # Stop + delete all data volumes

---

### Adding LangChain

If you want to add a LangChain Python service, create:
  ./langchain_app/
    ├── main.py            (FastAPI app using LangChain + Ollama + pgvector)
    ├── requirements.txt
    └── Dockerfile

Then add a service block to docker-compose.yml:

  langchain-app:
    build: ./langchain_app
    container_name: langchain-app
    ports:
      - "8000:8000"
    environment:
      - OLLAMA_BASE_URL=http://ollama:11434
      - DATABASE_URL=postgresql://ai_user:password@postgres:5432/ai_db
    depends_on:
      - ollama
      - postgres
    networks:
      - ai_network
