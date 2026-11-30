# Repositório de prompts e rastreabilidade

Este documento organiza os principais pedidos de apoio à IA associados às etapas de desenvolvimento do Venue Intelligence e relaciona cada tema aos arquivos e às validações do projeto.

**Importante:** os textos abaixo são sínteses/reconstruções para documentação, elaboradas a partir das funcionalidades e dos problemas descritos pela equipe. Não devem ser tratados como transcrições literais de conversas. As datas e os nomes das ferramentas/modelos não foram preservados no material enviado e precisam ser acrescentados somente quando forem recuperados.

## 1. Como manter o histórico

Para cada prompt efetivamente utilizado, registrar:

- identificador;
- data da interação;
- ferramenta e modelo utilizados;
- prompt original, sem reescrever;
- objetivo da solicitação;
- arquivos ou funcionalidades afetadas;
- ajustes feitos pela equipe;
- como o resultado foi conferido.

As alterações deste documento podem ser acompanhadas pelo histórico de commits do GitHub. Para melhorar a rastreabilidade, a equipe pode guardar cada transcrição original em arquivo separado e referenciá-la na tabela abaixo.

## 2. Matriz de rastreabilidade

| ID | Tema | Repositórios/artefatos relacionados | Como conferir |
|---|---|---|---|
| PRM-01 | Comunicação entre Backend e serviço de IA | `api-venue/app/services/ai_client.py`, `app/contracts.py`; `venue-inteligence-ia/main.py` e `contracts.py` | Testes de contrato e teste de comunicação HTTP do Backend. |
| PRM-02 | Detecção de pessoas e classificação por zona | `venue-inteligence-ia/vision.py`; `api-venue/app/routers/telemetry.py`; Frontend `src/services/` | Vídeos sintéticos, cenário `yolo-scan` e revisão das coordenadas por zona. |
| PRM-03 | Delimitação de regiões de fila e estande | Componentes de análise de vídeo no Frontend e polígonos em `vision.py` | Conferência da classificação nos vídeos utilizados pela equipe. |
| PRM-04 | Contingência e indisponibilidade do serviço de IA | `api-venue/app/services/resilience.py` e `ai_engine.py` | Testes automatizados dos cenários `502`, `503` e `504`. |
| PRM-05 | Predição de filas | `venue-inteligence-ia/prediction.py`; `api-venue/app/routers/predicoes.py` | Testes do cálculo e revisão das projeções de 5, 10 e 15 minutos. |
| PRM-06 | Consulta e streaming de vídeos do Drive | `api-venue/app/services/google_drive.py`, `app/routers/videos.py` | Testes de listagem, link assinado e streaming com cabeçalho `Range`. |
| PRM-07 | Dashboard e atualização em tempo real | `venue-intelligence-ui/src/`; `api-venue/app/services/event_bus.py` e `app/routers/stream.py` | Build/lint do Frontend e conferência da integração com a API. |
| PRM-08 | Documentação e implantação dos serviços | READMEs dos três repositórios e `docs/entrega-final/` | Revisão de comandos, variáveis de ambiente e configuração de deploy. |

## 3. Sínteses dos pedidos por etapa

Os textos abaixo descrevem o tipo de solicitação associado a cada etapa. Para a entrega final, devem ser substituídos ou acompanhados das transcrições originais quando a equipe conseguir recuperá-las.

### PRM-01 — Integração entre Backend e serviço de IA

**Síntese reconstruída:** solicitar uma comunicação HTTP entre o Backend FastAPI e o serviço separado de IA, com contratos Pydantic, autenticação por `X-AI-Secret`, timeout configurável e tratamento para indisponibilidade.

**Arquivos relacionados:** `app/services/ai_client.py`, `app/contracts.py`, `app/config.py` e arquivos correspondentes no serviço de IA.

### PRM-02 — Detecção de pessoas por YOLO

**Síntese reconstruída:** implementar detecção da classe `person`, separar pessoas nas regiões de fila e estande e retornar coordenadas normalizadas. Considerar um modo de simulação quando não houver vídeo ou dependências para inferência real.

**Arquivos relacionados:** `vision.py`, `app/services/yolo_vision.py` e `app/routers/telemetry.py`.

### PRM-03 — Regiões de interesse no vídeo

**Síntese reconstruída:** permitir a configuração das regiões de fila e estande e utilizar a posição da base da caixa de detecção para classificar cada pessoa na região correspondente.

**Arquivos relacionados:** componentes de análise de vídeo no Frontend e verificações de ponto em polígono do serviço Python.

### PRM-04 — Tratamento de falhas

**Síntese reconstruída:** estruturar respostas diferentes para sensor offline, timeout e indisponibilidade do serviço de IA, mantendo indicadores estimados e identificando o modo de contingência.

**Arquivos relacionados:** `app/services/resilience.py`, `app/services/ai_engine.py` e testes da API.

### PRM-05 — Predição de filas

**Síntese reconstruída:** calcular uma tendência a partir do histórico de tempo de espera e projetar os valores para 5, 10 e 15 minutos, retornando nível de alerta e confiança.

**Arquivos relacionados:** `prediction.py`, `app/routers/predicoes.py` e contratos correspondentes.

### PRM-06 — Vídeos armazenados no Google Drive

**Síntese reconstruída:** listar os vídeos de uma pasta externa e permitir sua reprodução pela API, sem manter arquivos pesados no repositório Git ou no pacote de deploy.

**Arquivos relacionados:** `app/services/google_drive.py`, `app/routers/videos.py` e variáveis de ambiente do Drive.

### PRM-07 — Dashboard e tempo real

**Síntese reconstruída:** organizar a interface de monitoramento e conectar os indicadores às rotas da API, incluindo atualização por WebSocket/SSE.

**Arquivos relacionados:** componentes e serviços do Frontend, `app/services/event_bus.py` e `app/routers/stream.py`.

### PRM-08 — Documentação e implantação

**Síntese reconstruída:** documentar a instalação, variáveis de ambiente, execução local, integração entre serviços e limitações conhecidas.

**Arquivos relacionados:** READMEs dos três repositórios e documentos de entrega.

## 4. Campos para completar com os registros originais

| ID | Data | Ferramenta/modelo | Link ou arquivo da conversa original |
|---|---|---|---|
| PRM-01 | [PREENCHER] | [PREENCHER] | [PREENCHER] |
| PRM-02 | [PREENCHER] | [PREENCHER] | [PREENCHER] |
| PRM-03 | [PREENCHER] | [PREENCHER] | [PREENCHER] |
| PRM-04 | [PREENCHER] | [PREENCHER] | [PREENCHER] |
| PRM-05 | [PREENCHER] | [PREENCHER] | [PREENCHER] |
| PRM-06 | [PREENCHER] | [PREENCHER] | [PREENCHER] |
| PRM-07 | [PREENCHER] | [PREENCHER] | [PREENCHER] |
| PRM-08 | [PREENCHER] | [PREENCHER] | [PREENCHER] |
