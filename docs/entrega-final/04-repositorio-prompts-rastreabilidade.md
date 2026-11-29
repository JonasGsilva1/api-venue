# Repositório de Prompts e Rastreabilidade Técnica — Evento.ai

Este documento centraliza o histórico estruturado dos **prompts de engenharia de software, visão computacional e integração** utilizados no desenvolvimento do ecossistema **Evento.ai** (Venue Intelligence), estabelecendo a rastreabilidade direta entre cada solicitação feita aos modelos de IA generativa, os artefatos de código produzidos nos três repositórios e os ciclos de validação técnica.

---

## 1. Metodologia de Rastreabilidade

Para garantir auditabilidade e reprodutibilidade do uso de IA generativa durante a Residência Tecnológica, cada interação relevante foi catalogada segundo quatro eixos:

1. **Identificador e Fase (`PRM-XX`):** Etapa do ciclo de vida (Arquitetura, Motor de Visão/IA, Resiliência, Frontend ou Documentação).
2. **Prompt Estruturado (Intenção e Restrições):** Contexto técnico, contratos exigidos e regras de negócio fornecidas ao LLM.
3. **Artefatos Rastreados no Código:** Arquivos e módulos efetivamente criados ou refatorados nos repositórios `api-venue`, `venue-intelligence-ia` e `venue-intelligence-ui`.
4. **Refinamento e Validação:** Ajustes humanos/iterativos realizados após testes unitários (`pytest`) ou testes com vídeos sintéticos.

---

## 2. Matriz Resumida de Rastreabilidade (Prompt → Código → Validação)

| ID | Módulo / Fase | Repositório(s) | Artefatos Gerados / Impactados | Critério de Validação |
| :--- | :--- | :--- | :--- | :--- |
| `PRM-01` | Arquitetura Desacoplada & Contratos REST | `api-venue` / `venue-intelligence-ia` | `app/contracts.py`, `app/services/ai_client.py`, `contracts.py`, `main.py` | Testes de contrato (`test_ai_service_separado.py`) |
| `PRM-02` | Pipeline YOLOv8n & Segmentação Espacial | `venue-intelligence-ia` / `api-venue` | `vision.py`, `app/routers/telemetry.py` (`POST /yolo-scan`) | Contagem em vídeos sintéticos e fallback óptico |
| `PRM-03` | Demarcação Interativa de Polígonos (ROI) | `venue-intelligence-ui` / `venue-intelligence-ia` | Componentes de canvas/polígono no Frontend + parser de coordenadas `0..1000` em `vision.py` | Recorte espacial entre zona de `FILA` e `ESTANDE` |
| `PRM-04` | Matriz de Resiliência & *Graceful Degradation* | `api-venue` | `app/services/resilience.py`, `app/services/ai_engine.py` | Simulação de falhas HTTP `502`, `503` e `504` via `pytest` |
| `PRM-05` | Predição de Gargalos por Regressão Linear | `venue-intelligence-ia` / `api-venue` | `prediction.py`, `app/routers/predicoes.py` (`/filas`, `/gargalos`) | Projeção temporal (`+5`, `+10`, `+15` min) e confiança |
| `PRM-06` | Integração Leve de Vídeos via Google Drive | `api-venue` | `app/config.py`, `app/routers/telemetry.py` (`GOOGLE_DRIVE_APPS_SCRIPT_URL`) | Listagem e streaming remoto sem binários no Git |
| `PRM-07` | Dashboard Operacional & Semáforo em Tempo Real | `venue-intelligence-ui` | `src/` (Mapa da arena, alertas preditivos, acionamento de fluxo) | Integração ponta a ponta com `VITE_API_BASE_URL` |
| `PRM-08` | Padronização de Documentação & Implantação | Todos os 3 repositórios | `README.md` (3 repos) e `docs/entrega-final/01..04` | Revisão de contratos, variáveis `.env` e deploy Render |

---

## 3. Catálogo Detalhado de Prompts e Evolução Iterativa

### `PRM-01` — Desacoplamento entre Backend Orquestrador e Microsserviço de IA
* **Contexto / Objetivo:** Separar a API transacional e de telemetria (`api-venue`) do serviço pesado de inferência (`venue-intelligence-ia`), impondo orçamento estrito de latência (`2.5s`) e autenticação entre serviços.
* **Prompt Utilizado (Síntese Estruturada):**
  > *"Projete a comunicação HTTP assíncrona em Python (FastAPI + httpx) entre o backend `api-venue` e um microsserviço stateless `venue-intelligence-ia`. Defina contratos Pydantic estritos (`contracts.py`) para entrada de telemetria e saída de inferência, autenticação via cabeçalho `X-AI-Secret`, timeout configurável (`AI_TIMEOUT_SEG=2.5`) e acionamento automático de fallback local caso o serviço remoto não responda."*
* **Artefatos Rastreados:**
  * `api-venue`: `app/services/ai_client.py`, `app/contracts.py`, `app/config.py`
  * `venue-intelligence-ia`: `main.py`, `contracts.py`, `config.py`
* **Refinamento Aplicado:** Inclusão do header `Retry-After: 30` no modo de contingência (`503`) e flexibilização da chave `AI_ENGINE_SECRET` quando vazia em ambiente de desenvolvimento local.

---

### `PRM-02` — Detecção de Pessoas com YOLOv8n e Separação Fila vs. Estande
* **Contexto / Objetivo:** Contabilizar separadamente clientes aguardando atendimento (`FILA`) e operadores trabalhando (`ESTANDE`) a partir de frames de vídeo, sem armazenar imagens pessoais (conformidade LGPD / privacidade por design).
* **Prompt Utilizado (Síntese Estruturada):**
  > *"Implemente em Python (`vision.py`) um pipeline de visão computacional usando Ultralytics YOLOv8n (`yolov8n.pt`) focado exclusivamente na classe `person`. Converta as caixas delimitadoras (bounding boxes) em centróides normalizados na escala `0..1000` e classifique cada detecção conforme polígonos configurados para `fila` e `estande`. Caso o peso do modelo ou vídeo real não esteja disponível, forneça uma simulação óptica calibrada (`SIMULACAO_OPTICA_BORDA`) mantendo o mesmo contrato JSON."*
* **Artefatos Rastreados:**
  * `venue-intelligence-ia`: `vision.py`, `inference.py`
  * `api-venue`: `app/routers/telemetry.py` (`POST /api/v1/telemetry/yolo-scan`)
* **Refinamento Aplicado:** Após testes com vídeos gerados por IA (documentados em `02-prompts-falhas-validacao.md`), ajustou-se o limiar de confiança e o cálculo de área útil em $\text{m}^2$ para evitar falsos positivos entre equipe interna e público da fila.

---

### `PRM-03` — Evolução: Demarcação Customizada de Zonas de Análise no Vídeo (ROI)
* **Contexto / Objetivo:** Permitir que o operador delimite visualmente no painel qual região do vídeo corresponde à área de monitoramento/fila, evitando interferência de transeuntes fora da zona de interesse.
* **Prompt / Iteração Técnica Aplicada:**
  > *"Adicione suporte no frontend (`venue-intelligence-ui`) e no payload de análise óptica para demarcar manualmente o polígono/região de interesse (ROI) diretamente sobre o player de vídeo, enviando os vértices normalizados para que o motor YOLO filtre as detecções apenas dentro da área demarcada."*
* **Artefatos Rastreados:**
  * `venue-intelligence-ui`: Camada de sobreposição interativa de demarcação no player de vídeo e serialização de coordenadas.
  * `venue-intelligence-ia`: `vision.py` e `contracts.py` (validação geométrica ponto-no-polígono).
* **Refinamento Aplicado:** Normalização das coordenadas do canvas HTML para a escala relativa (`0..1000`), garantindo independência da resolução original do vídeo transmitido.

---

### `PRM-04` — Matriz de Resiliência Operacional (`201`, `502`, `503`, `504`)
* **Contexto / Objetivo:** Garantir que oscilações de rede, queda de câmera ou lentidão no motor de IA não interrompam o painel operacional durante um evento ao vivo.
* **Prompt Utilizado (Síntese Estruturada):**
  > *"Crie um módulo de resiliência (`resilience.py`) para a rota `/api/v1/telemetry/frame-analysis` que trate quatro cenários explícitos: `201 TEMPO_REAL` (inferência nominal), `502 FALLBACK_502` (sensor offline usando média histórica de 15 min), `504 MEDIA_MOVEL_504` (timeout > 2.5s usando média móvel de 3 min) e `503 CONTINGENCIA_503` (circuit breaker aberto estimando fila pelo ritmo de transações POS/NFC)."*
* **Artefatos Rastreados:**
  * `api-venue`: `app/services/resilience.py`, `app/services/ai_engine.py`, `tests/test_api_unificada.py`
* **Refinamento Aplicado:** Padronização do campo `modo_operacao` no JSON de resposta para que o frontend exiba visualmente ao operador quando um dado é em tempo real ou estimado por contingência.

---

### `PRM-05` — Predição de Gargalos e Projeção Temporal de Filas
* **Contexto / Objetivo:** Antecipar a formação de gargalos antes que a fila atinja nível crítico, gerando recomendações acionáveis para a equipe de campo.
* **Prompt Utilizado (Síntese Estruturada):**
  > *"Implemente em `prediction.py` um modelo leve de regressão linear sobre a série temporal recente de ocupação e vazão de atendimento para projetar o tempo de espera e lotação em `+5`, `+10` e `+15` minutos, retornando também um índice de confiança e a recomendação operacional (ex.: abertura de caixa/guichê adicional)."*
* **Artefatos Rastreados:**
  * `venue-intelligence-ia`: `prediction.py` (`POST /ai/v1/predicoes/calcular`)
  * `api-venue`: `app/routers/predicoes.py` (`GET /filas`, `GET /gargalos`, `POST /acionar-fluxo`)

---

### `PRM-06` — Carregamento Dinâmico de Vídeos via Google Drive
* **Contexto / Objetivo:** Eliminar arquivos `.mp4` pesados do controle de versão Git e dos contêineres de deploy no Render.
* **Prompt Utilizado (Síntese Estruturada):**
  > *"Refatore o carregamento de vídeos de demonstração no backend FastAPI para consultar uma URL de integração com Google Drive (`GOOGLE_DRIVE_APPS_SCRIPT_URL`), listando os vídeos disponíveis e realizando streaming/leitura de frames sob demanda sem persistir arquivos grandes no repositório."*
* **Artefatos Rastreados:**
  * `api-venue`: `app/config.py`, `app/routers/telemetry.py`, `.env.example`

---

### `PRM-07` — Dashboard Operacional React/Vite e Acionamento Preditivo
* **Contexto / Objetivo:** Construir uma interface limpa, responsiva e orientada a decisão rápida para gestores de arena/evento.
* **Prompt Utilizado (Síntese Estruturada):**
  > *"Desenvolva um dashboard operacional em React + Vite (`venue-intelligence-ui`) integrado à API `api-venue` via `VITE_API_BASE_URL`, exibindo mapa das zonas com semáforo de lotação (verde/amarelo/vermelho), painel de alertas preditivos com botão de acionamento de fluxo e visualização da análise óptica de vídeo."*
* **Artefatos Rastreados:**
  * `venue-intelligence-ui`: Componentes do mapa da arena, cards de telemetria, painel de alertas e integração HTTP.

---

## 4. Governança e Boas Práticas Adotadas no Uso de IA

* **Validação Determinística:** Nenhum código gerado por LLM foi integrado diretamente sem passar pela suíte automatizada (`pytest -v` em `api-venue` e `venue-intelligence-ia`) e validação de build (`npm run build` em `venue-intelligence-ui`).
* **Privacidade by Design:** Os prompts de visão computacional foram restritos desde a concepção para descartar armazenamento de imagens faciais ou identificação biométrica, trafegando apenas contagens agregadas e coordenadas espaciais anônimas.
* **Rastreabilidade de Limitações:** Todas as divergências observadas entre vídeos sintéticos gerados por IA e cenários reais foram documentadas em `docs/entrega-final/02-prompts-falhas-validacao.md`.