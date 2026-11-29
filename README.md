# Evento.ai — Backend & Motor de Inteligência de Filas

API principal do ecossistema **Evento.ai** (Venue Intelligence), responsável pela telemetria em tempo real de câmeras e sensores POS/NFC, orquestração com o serviço desacoplado de Visão Computacional / IA, predição de gargalos e resiliência operacional com *Graceful Degradation*.

---

## Ecossistema de Repositórios

O projeto é estruturado em três repositórios independentes que se comunicam via contratos HTTP/REST:

* **Backend (este repositório):** [https://github.com/JonasGsilva1/api-venue.git](https://github.com/JonasGsilva1/api-venue.git) — API FastAPI, persistência (PostgreSQL/Supabase com fallback em memória), matriz de resiliência (`502`/`503`/`504`), barramento de eventos e integração com vídeos externos.
* **Motor de IA / Visão Computacional:** [https://github.com/JonasGsilva1/venue-inteligence-ia.git](https://github.com/JonasGsilva1/venue-inteligence-ia.git) — Microsserviço de inferência, detecção espacial (YOLOv8 / simulação óptica calibrada) e projeção preditiva de filas.
* **Frontend (Dashboard Operacional):** [https://github.com/luizaaraujo22022-lab/venue-intelligence-ui.git](https://github.com/luizaaraujo22022-lab/venue-intelligence-ui.git) — Painel web de monitoramento do mapa da arena, semáforo de lotação e acionamento preditivo.

---

## Arquitetura e Decisões Técnicas

* **Desacoplamento Backend ↔ IA (`app/services/ai_client.py`):** O backend comunica-se com o motor remoto via HTTP autenticado (`X-AI-Secret`) com orçamento estrito de latência (`AI_TIMEOUT_SEG`, padrão `2.5s`). Caso `AI_ENGINE_URL` não esteja definida ou o serviço remoto oscile, o backend aciona rotinas locais de contingência sem interromper o atendimento.
* **Resiliência HTTP e Circuit Breaker (`app/services/resilience.py`):**
  * `201 TEMPO_REAL`: Inferência concluída dentro do limite de latência.
  * `502 FALLBACK_502`: Sensor/câmera `OFFLINE` — estima lotação e espera pela média histórica dos últimos 15 minutos da zona.
  * `504 MEDIA_MOVEL_504`: Timeout do motor de IA (`> 2.5s`) — aplica *Graceful Degradation* usando a média móvel dos últimos 3 minutos.
  * `503 CONTINGENCIA_503`: Motor de IA indisponível — abre o *Circuit Breaker* (retornando `Retry-After: 30`) e estima a fila pelo ritmo de transações na catraca/NFC.
* **Armazenamento Leve de Mídia (Google Drive):** Os vídeos de teste são consumidos externamente via integração com Google Drive (`GOOGLE_DRIVE_APPS_SCRIPT_URL`), evitando artefatos pesados no repositório Git e no deploy.
* **Persistência Híbrida:** Suporte a PostgreSQL/Supabase via `DATABASE_URL` com *fallback* automático para repositório em memória (`memory_db.py`) para execução local imediata.

---

## Estrutura do Projeto

api-venue/
├── app/
│   ├── main.py                  # Inicialização FastAPI, middlewares e handlers de erro
│   ├── config.py                # Configurações e leitura de variáveis de ambiente
│   ├── auth.py                  # Autenticação por token Bearer e perfis de acesso
│   ├── contracts.py             # Contratos Pydantic de entrada e saída
│   ├── routers/
│   │   ├── telemetry.py         # /api/v1/telemetry/frame-analysis, /yolo-scan e /inferencia
│   │   └── predicoes.py         # /api/v1/predicoes/gargalos, /filas e /acionar-fluxo
│   ├── services/
│   │   ├── ai_client.py         # Cliente HTTP assíncrono para o motor de IA remoto
│   │   ├── ai_engine.py         # Fallback local de inferência e regras de semáforo
│   │   ├── resilience.py        # Estratégias de contingência 502, 503 e 504
│   │   └── event_bus.py         # Publicação de eventos em tempo real
│   └── repositories/            # Repositório em memória e integração PostgreSQL
├── docs/
│   └── entrega-final/           # Documentação técnica e análise de validação
├── tests/
│   ├── test_ai_service_separado.py
│   ├── test_api_unificada.py
│   └── test_postgres_repository.py
├── .env.example
├── docker-compose.yml
├── Dockerfile
├── requirements.txt
└── requirements-dev.txt

---

## Como Executar Localmente

### 1. Clonar e configurar o ambiente

git clone https://github.com/JonasGsilva1/api-venue.git
cd api-venue
python -m venv .venv

Ative o ambiente virtual:
* **Windows (PowerShell):** `.\.venv\Scripts\Activate.ps1`
* **Linux/macOS:** `source .venv/bin/activate`

Instale as dependências:

pip install -r requirements.txt -r requirements-dev.txt

### 2. Variáveis de ambiente

Copie o arquivo de exemplo e ajuste conforme necessário:

cp .env.example .env

Principais variáveis configuráveis:
* `AI_ENGINE_URL`: URL do microsserviço `venue-inteligence-ia` (se vazio, utiliza o motor de fallback local).
* `AI_ENGINE_SECRET`: Chave compartilhada enviada no cabeçalho `X-AI-Secret`.
* `AI_TIMEOUT_SEG`: Tempo máximo de espera pela inferência remota (padrão: `2.5`).
* `DATABASE_URL`: String de conexão PostgreSQL/Supabase (opcional; usa memória local se omitida).
* `GOOGLE_DRIVE_APPS_SCRIPT_URL`: Endpoint de integração para listagem/streaming de vídeos no Google Drive.

### 3. Subir a aplicação

uvicorn app.main:app --reload --port 8000

A documentação interativa (Swagger UI) estará disponível em `http://localhost:8000/docs`.

---

## Testes Automatizados

Para validar os contratos, o desacoplamento com o serviço de IA, a resiliência (`502`/`503`/`504`) e a camada de persistência:

pytest -v

---

## Principais Endpoints

| Método | Rota | Descrição |
| :--- | :--- | :--- |
| `POST` | `/api/v1/telemetry/frame-analysis` | Recebe coordenadas anônimas `(x, y)` e dados POS/NFC; retorna status `201`, `502`, `503` ou `504`. |
| `POST` | `/api/v1/telemetry/yolo-scan` | Executa detecção de pessoas no frame separando zonas de `fila` e `estande`. |
| `POST` | `/api/v1/inferencia` | Calcula lotação, densidade, tempo de espera e cor do semáforo sem persistir histórico. |
| `GET` | `/api/v1/predicoes/gargalos` | Retorna o alerta preditivo ativo de formação de gargalo e ação recomendada. |
| `GET` | `/api/v1/predicoes/filas` | Projeta o tempo de espera das zonas para `5`, `10` e `15` minutos com índice de confiança. |
| `POST` | `/api/v1/predicoes/acionar-fluxo` | Registra a execução da ação operacional recomendada e atualiza o status do evento. |

---

## Documentação Complementar

* `docs/entrega-final/01-integracoes-ia-prompts.md` — Arquitetura das integrações de IA, contratos de entrada/saída e regras de inferência.
* `docs/entrega-final/02-prompts-falhas-validacao.md` — Análise de falhas, limitações com vídeos sintéticos, integração Google Drive e validação.
* `docs/entrega-final/03-roteiro-pitch-e-custos.md` — Roteiro de apresentação técnica, métricas de desempenho e estimativa de custos.
* `docs/entrega-final/04-repositorio-prompts-rastreabilidade.md` — Repositório estruturado de prompts, rastreabilidade código-artefato e validação iterativa.