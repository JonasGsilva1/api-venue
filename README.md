# Venue Intelligence Core — Backend

API responsável por receber dados de telemetria, organizar as informações do evento, consultar o serviço separado de IA, registrar leituras e disponibilizar os resultados para o dashboard.

O Backend é desenvolvido em Python com FastAPI. Ele também oferece autenticação por token, persistência PostgreSQL, integração com vídeos do Google Drive e canais de atualização em tempo real.

## Repositórios do projeto

- **Backend:** https://github.com/JonasGsilva1/api-venue
- **Frontend:** https://github.com/luizaaraujo22022-lab/venue-intelligence-ui
- **Serviço de IA:** https://github.com/JonasGsilva1/venue-inteligence-ia

## Como as partes se comunicam

O projeto está dividido em três repositórios:

1. **Frontend (`venue-intelligence-ui`)**: apresenta o dashboard. Na análise principal de vídeo, executa o modelo YOLOv8n ONNX no navegador e envia ao Backend as coordenadas e os dados de telemetria produzidos pela análise.
2. **Backend (`api-venue`)**: recebe e valida as requisições, aplica as regras de negócio, consulta ou grava os dados no repositório ativo e encaminha cálculos ao serviço de IA quando configurado.
3. **Serviço de IA (`venue-inteligence-ia`)**: disponibiliza endpoints para inferência, varredura de um frame de vídeo e projeção de filas. O Backend o acessa por HTTP.

O fluxo principal de análise no navegador não envia o arquivo de vídeo inteiro para `POST /api/v1/telemetry/frame-analysis`: envia coordenadas normalizadas e informações da leitura. Existe também uma rota separada, `POST /api/v1/telemetry/yolo-scan`, para solicitar ao serviço de IA a análise de um frame identificado por origem e índice. Nesse segundo fluxo, o arquivo precisa estar acessível no ambiente em que o serviço de IA executa; a rota não faz upload do vídeo.

## Principais responsabilidades

- Receber e validar leituras de telemetria;
- calcular e registrar indicadores por zona;
- comunicar-se com o serviço de IA por HTTP, usando o cabeçalho `X-AI-Secret` quando há segredo configurado;
- solicitar projeções de filas para 5, 10 e 15 minutos;
- aplicar estratégias de contingência quando há sensor offline, timeout ou indisponibilidade do serviço de IA;
- manter dados no PostgreSQL/Supabase quando `DATABASE_URL` está configurada, ou usar armazenamento em memória no desenvolvimento sem banco;
- listar e transmitir vídeos hospedados no Google Drive;
- disponibilizar atualizações por WebSocket e Server-Sent Events (SSE).

## Tecnologias

- Python;
- FastAPI e Uvicorn;
- Pydantic;
- PostgreSQL e psycopg2;
- Supabase como serviço gerenciado de PostgreSQL;
- HTTPX para chamadas HTTP assíncronas;
- PyJWT para tokens;
- pytest para testes automatizados.

## Estrutura do projeto

```text
api-venue/
├── app/
│   ├── main.py                 # Inicialização da API, middlewares e health checks
│   ├── config.py               # Leitura e validação das variáveis de ambiente
│   ├── auth.py                 # Validação de tokens e papéis de acesso
│   ├── contracts.py            # Contratos Pydantic
│   ├── routers/                # Rotas HTTP, WebSocket e SSE
│   ├── services/               # Cliente de IA, Google Drive, inferência e resiliência
│   └── repositories/           # Repositórios PostgreSQL e em memória
├── docs/entrega-final/         # Documentação da entrega
├── tests/                      # Testes automatizados
├── .env.example
├── Dockerfile
├── docker-compose.yml
├── render.yaml
├── requirements.txt
└── requirements-dev.txt
```

## Requisitos

- Python 3.10 ou superior;
- pip;
- acesso ao PostgreSQL/Supabase, caso queira executar com persistência;
- URL e segredo do serviço de IA, caso queira utilizar a integração remota;
- URL do Google Apps Script ou credenciais da Google Drive API, caso queira listar e reproduzir vídeos do Drive.

## Instalação e execução local

### 1. Clonar o repositório

```bash
git clone https://github.com/JonasGsilva1/api-venue.git
cd api-venue
```

### 2. Criar e ativar o ambiente virtual

Windows PowerShell:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

Git Bash, Linux ou macOS:

```bash
python -m venv .venv
source .venv/bin/activate
```

### 3. Instalar as dependências

```bash
pip install -r requirements.txt -r requirements-dev.txt
```

### 4. Configurar variáveis de ambiente

Copie `.env.example` para `.env` e preencha somente as configurações dos serviços que serão utilizados.

No Git Bash:

```bash
cp .env.example .env
```

No PowerShell:

```powershell
Copy-Item .env.example .env
```

Principais variáveis:

| Variável | Finalidade |
|---|---|
| `DATABASE_URL` | Conexão com PostgreSQL/Supabase. Quando vazia, a aplicação usa o repositório em memória. |
| `DATABASE_POOL_MIN` / `DATABASE_POOL_MAX` | Limites do pool de conexões PostgreSQL. |
| `DATABASE_CONNECT_TIMEOUT` | Tempo limite para conectar ao banco. |
| `AI_ENGINE_URL` | URL base do serviço separado de IA. Quando vazia, o Backend usa os mecanismos locais de fallback disponíveis. |
| `AI_ENGINE_SECRET` | Segredo compartilhado enviado no cabeçalho `X-AI-Secret`. Configure o mesmo valor no Backend e no serviço de IA. |
| `AI_ENGINE_TIMEOUT_SEG` | Limite de espera da inferência remota, em segundos. O padrão do código é 2,5. |
| `GOOGLE_DRIVE_APPS_SCRIPT_URL` | URL do Web App do Google Apps Script usado para listar e obter links de vídeos. |
| `GOOGLE_DRIVE_API_KEY` / `GOOGLE_DRIVE_FOLDER_ID` | Alternativa de integração com Google Drive API v3 quando o Apps Script não é usado. |
| `JWT_SECRET` | Chave de assinatura dos tokens e dos links temporários de vídeo. Deve ser alterada no ambiente publicado. |
| `JWT_EXPIRACAO_MIN` | Tempo de validade do token JWT, em minutos. |
| `DEV_TOKEN` | Token fixo de desenvolvimento aceito como administrador. Não usar o valor de exemplo em produção. |
| `AUTH_DEV_ISSUER` | Habilita/desabilita a rota de emissão de tokens de desenvolvimento. |
| `AUTH_PERMISSIVE` | Modo permissivo de autenticação. Manter `false` fora de ambientes locais controlados. |
| `CORS_ORIGINS` | Origens permitidas pelo CORS, separadas por vírgula. |
| `WINDOW_TIME_MIN` / `DESLOCAMENTO_MEDIO_MIN` | Parâmetros usados nos cálculos de analytics. |

Para Supabase, a equipe informou o uso do Transaction Pooler na porta `6543`, com SSL obrigatório. O código normaliza a URL e adiciona `sslmode=require` quando identifica um host Supabase e esse parâmetro ainda não existe. A URL real contém credenciais e não deve ser incluída no Git.

### 5. Iniciar a API

```bash
uvicorn app.main:app --reload --port 8000
```

A API ficará disponível em `http://localhost:8000`. A documentação interativa pode ser acessada em `http://localhost:8000/docs`.

## Autenticação e cuidados de desenvolvimento

A API usa tokens Bearer com papéis de acesso. A rota `POST /api/v1/auth/token` emite tokens de desenvolvimento quando `AUTH_DEV_ISSUER` está habilitada. O `.env.example` contém valores demonstrativos para facilitar testes locais.

A rota `POST /api/v1/auth/login` da versão fornecida funciona como fluxo simplificado de demonstração: o código atual emite um token a partir do e-mail recebido e não implementa validação de senha contra uma base de usuários. Portanto, esse fluxo não deve ser apresentado como autenticação de produção.

Antes de qualquer publicação real:

- substitua `JWT_SECRET` por um segredo forte e exclusivo;
- altere/remova `DEV_TOKEN`;
- defina `AUTH_DEV_ISSUER=false` se a emissão de tokens de teste não for necessária;
- mantenha `AUTH_PERMISSIVE=false`;
- configure `AI_ENGINE_SECRET` com o mesmo segredo no Backend e no serviço de IA;
- não envie arquivos `.env` ou credenciais ao GitHub.

## Integração com o serviço de IA

Quando `AI_ENGINE_URL` está configurada, o Backend chama o serviço separado pelos endpoints:

- `POST /ai/v1/inferencia`;
- `POST /ai/v1/yolo-scan`;
- `POST /ai/v1/predicoes/calcular`.

As chamadas usam `X-AI-Secret` quando `AI_ENGINE_SECRET` está preenchida. Se `AI_ENGINE_URL` estiver vazia, o Backend utiliza a lógica local disponível em `app/services/ai_engine.py` e `app/services/yolo_vision.py`.

A execução real de YOLO no serviço remoto depende de o vídeo estar acessível no ambiente do serviço e das bibliotecas de visão computacional estarem instaladas. Caso essas condições não sejam atendidas, o serviço retorna o modo `SIMULACAO_OPTICA_BORDA`. O arquivo `requirements.txt` do serviço de IA deve ser conferido antes de afirmar que o YOLO real está ativo no deploy: na versão analisada, ele não lista OpenCV, NumPy ou Ultralytics.

## Integração com Google Drive

A rota `GET /api/v1/videos` lista os vídeos disponíveis na pasta configurada. A opção preferencial é `GOOGLE_DRIVE_APPS_SCRIPT_URL`; como alternativa, podem ser usados `GOOGLE_DRIVE_API_KEY` e `GOOGLE_DRIVE_FOLDER_ID`.

Para cada vídeo, a API retorna metadados e um `content_url` temporário. O endpoint de conteúdo encaminha o streaming ao provedor e repassa o cabeçalho `Range`, permitindo que o player avance ou retroceda no vídeo. O link temporário é assinado com HMAC-SHA256 e expira após uma hora.

A pasta do Drive e o Apps Script precisam estar configurados conforme as permissões definidas pela equipe. A listagem/reprodução dos vídeos em nuvem é uma funcionalidade diferente da janela do Frontend que analisa um arquivo selecionado localmente; a seleção no Drive não equivale, por si só, a um upload para a análise.

## Persistência

O Backend seleciona o repositório conforme `DATABASE_URL`:

- com `DATABASE_URL`: utiliza `PostgresDB`, conectado ao PostgreSQL/Supabase por pool de conexões;
- sem `DATABASE_URL`: utiliza `MemoryDB`, adequado para desenvolvimento e testes, mas os dados mantidos somente em memória não sobrevivem à reinicialização.

O endpoint `GET /health/db` informa o repositório ativo e o resultado da verificação de conectividade. A estrutura/tabelas do banco Supabase precisam estar preparadas para a versão da aplicação.

## Endpoints principais

| Método | Rota | Descrição |
|---|---|---|
| `GET` | `/health` | Estado geral da API. |
| `GET` | `/health/db` | Estado e latência do repositório de dados ativo. |
| `POST` | `/api/v1/auth/token` | Emissão de token de desenvolvimento, se habilitada. |
| `POST` | `/api/v1/auth/login` | Fluxo simplificado de login usado pela interface nesta versão. |
| `POST` | `/api/v1/telemetry/frame-analysis` | Recebe coordenadas e dados de telemetria, calcula indicadores e registra a leitura. |
| `POST` | `/api/v1/telemetry/yolo-scan` | Solicita análise de um frame por origem/índice e registra resultados por zona. |
| `POST` | `/api/v1/inferencia` | Calcula indicadores sem gravar uma leitura no histórico. |
| `GET` | `/api/v1/predicoes/gargalos` | Consulta o alerta de gargalo disponível. |
| `GET` | `/api/v1/predicoes/filas` | Solicita projeções de filas para 5, 10 e 15 minutos. |
| `POST` | `/api/v1/predicoes/acionar-fluxo` | Registra a execução de uma ação recomendada. |
| `GET` / `POST` | `/api/v1/ops/dispatch` | Consulta e registra despachos operacionais. |
| `GET` | `/api/v1/videos` | Lista vídeos armazenados em nuvem. |
| `GET` | `/api/v1/videos/{file_id}/content/{expiracao}/{assinatura}` | Transmite o conteúdo do vídeo com suporte a `Range`. |
| `GET` | `/api/v1/telemetry/stream` | Canal SSE de atualizações. |
| `WS` | `/api/v1/live/stream` | Canal WebSocket em tempo real. |

As rotas protegidas exigem token Bearer, salvo as rotas públicas de saúde e as exceções definidas na aplicação. Consulte o Swagger para contratos e permissões completos.

## Resiliência

A rota de análise de telemetria pode operar com modos diferentes:

- `TEMPO_REAL`: inferência concluída normalmente;
- `FALLBACK_502`: sensor/câmera offline; utiliza histórico recente quando disponível;
- `MEDIA_MOVEL_504`: timeout na chamada do serviço de IA; utiliza média móvel de leituras recentes;
- `CONTINGENCIA_503`: serviço de IA indisponível; utiliza estimativa baseada no ritmo de transações/catraca, conforme os dados disponíveis.

Esses modos mantêm a API responsiva, mas os resultados de contingência são estimativas e devem ser identificados como tal no dashboard.

## Testes automatizados

Instale também as dependências de desenvolvimento e execute:

```bash
pip install -r requirements-dev.txt
pytest -v
```

Na revisão do ZIP usado para esta documentação, a suíte foi executada em 30/11/2026 e apresentou **43 testes aprovados** (`43 passed`). Esse resultado se refere aos testes automatizados do Backend, não mede a precisão do YOLO em vídeos.

## Deploy no Render

O arquivo `render.yaml` declara um Web Service Python no plano Free, com instalação por `pip install -r requirements.txt` e inicialização por Uvicorn na porta disponibilizada pelo Render. As variáveis sensíveis (`DATABASE_URL`, `AI_ENGINE_URL`, `AI_ENGINE_SECRET` e `GOOGLE_DRIVE_APPS_SCRIPT_URL`) devem ser configuradas no painel do serviço, sem serem versionadas.

URL pública da API: **[PREENCHER COM A URL DO DEPLOY]**

## Documentação complementar

- `docs/entrega-final/01-integracoes-ia-prompts.md` — fluxo entre os repositórios, contratos, integrações de IA, vídeos e contingência.
- `docs/entrega-final/02-prompts-falhas-validacao.md` — exemplos reconstruídos de prompts, limitações e validação com vídeos sintéticos.
- `docs/entrega-final/03-roteiro-pitch-e-custos.md` — apresentação, custos, resultados de build/lint do Frontend e equipe.
- `docs/entrega-final/04-repositorio-prompts-rastreabilidade.md` — catálogo de prompts em forma de síntese e rastreabilidade dos artefatos.
