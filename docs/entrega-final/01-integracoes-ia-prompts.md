# Integrações de IA e funcionamento técnico

Este documento descreve como o Backend `api-venue` participa do fluxo de análise do Venue Intelligence e como se comunica com o Frontend, o serviço separado de IA, o PostgreSQL/Supabase e a integração com Google Drive.

## 1. Visão geral da arquitetura

O projeto está dividido em três repositórios:

- **Frontend (`venue-intelligence-ui`)**: dashboard React/TypeScript. Na janela de análise, carrega o modelo YOLOv8n no formato ONNX pelo ONNX Runtime Web, processa o vídeo selecionado no navegador e envia coordenadas/leituras ao Backend.
- **Backend (`api-venue`)**: API FastAPI que valida as requisições, organiza os dados, consulta o repositório ativo, aciona o serviço de IA e publica eventos para as telas conectadas.
- **Serviço de IA (`venue-inteligence-ia`)**: API FastAPI separada, sem acesso direto ao banco de dados do Backend. Recebe dados por HTTP, calcula inferências e predições ou tenta executar a varredura de um frame.

O Backend não recebe o arquivo MP4 na rota `frame-analysis`. Nesse caminho, ele recebe coordenadas normalizadas produzidas pelo Frontend. A rota `yolo-scan` é outro fluxo: recebe uma origem de vídeo e o índice do frame para que o serviço de IA tente localizar o arquivo no próprio ambiente.

## 2. Fluxos de análise de vídeo

### 2.1 Análise executada no navegador

1. O operador seleciona um arquivo local na janela **Analisar vídeo** do Frontend.
2. O Frontend carrega `yolov8n.onnx` com ONNX Runtime Web.
3. O runtime tenta usar WebGPU e pode recorrer a WASM, conforme suporte do navegador.
4. As detecções da classe `0` (`person`) são associadas às regiões de fila e estande.
5. O Frontend envia coordenadas e dados da leitura ao Backend por `POST /api/v1/telemetry/frame-analysis`.
6. O Backend calcula os indicadores, grava a leitura no repositório ativo e publica eventos para os clientes conectados.

O conteúdo binário do vídeo não é enviado nessa chamada. A API recebe os dados extraídos pelo processamento no cliente.

### 2.2 Varredura solicitada ao serviço de IA

O endpoint `POST /api/v1/telemetry/yolo-scan` recebe campos como `video_origem`, `frame_indice`, `pdv_fila_id` e `pdv_estande_id`. O Backend encaminha a solicitação ao serviço remoto em `POST /ai/v1/yolo-scan`, com `X-AI-Secret` quando o segredo está configurado.

O serviço tenta localizar o arquivo indicado no seu próprio sistema de arquivos. A rota não baixa automaticamente o vídeo do Google Drive e não recebe o arquivo enviado pelo navegador. Quando o vídeo não está acessível ou as dependências de visão não estão disponíveis, o código pode retornar `SIMULACAO_OPTICA_BORDA`.

Esse caminho deve ser diferenciado da análise ONNX executada no navegador.

## 3. Serviço de IA e contratos

Quando `AI_ENGINE_URL` está configurada, o cliente HTTP do Backend (`app/services/ai_client.py`) utiliza os endpoints do serviço separado:

| Chamada feita pelo Backend | Finalidade |
|---|---|
| `POST /ai/v1/inferencia` | Calcular pessoas, tempo de espera, densidade, semáforo e anomalias. |
| `POST /ai/v1/yolo-scan` | Solicitar análise de um frame identificado por vídeo e índice. |
| `POST /ai/v1/predicoes/calcular` | Calcular projeções a partir das amostras históricas de espera. |

O segredo entre serviços é enviado no cabeçalho `X-AI-Secret` quando `AI_ENGINE_SECRET` possui valor. O timeout configurável é `AI_ENGINE_TIMEOUT_SEG`, com padrão de 2,5 segundos no código.

Se `AI_ENGINE_URL` estiver vazia, o Backend utiliza rotinas locais. Para a inferência numérica, há lógica em `app/services/ai_engine.py`; para a varredura de vídeo, `app/services/yolo_vision.py` tenta abrir o arquivo localmente e executar YOLO se encontrar arquivo e dependências. Caso contrário, gera coordenadas de simulação óptica calibrada.

## 4. YOLOv8n, regiões e rastreamento

O fluxo visual considera a classe `0` do COCO (`person`). A classificação entre fila e estande utiliza regiões predefinidas na resolução de referência `640 × 360`:

- **Balcão/estande:** polígono com vértices `(30,80)`, `(320,80)`, `(320,340)` e `(30,340)`.
- **Fila:** polígono com vértices `(330,150)`, `(620,150)`, `(620,350)` e `(330,350)`.

No serviço Python analisado, o ponto usado para classificar a pessoa é a base central da caixa: `((x1 + x2) / 2, y2)`. O código consulta o ponto em cada polígono e converte a posição para coordenadas normalizadas entre `0` e `1000`.

O serviço remoto usa `YOLO.track(..., classes=[0], persist=True)` quando encontra o vídeo e as dependências. O repositório do Backend, no arquivo `app/services/yolo_vision.py`, contém implementação local de contingência semelhante.

### Parâmetros informados pela equipe

A equipe informou os seguintes valores para os fluxos de visão:

| Parâmetro | Frontend (ONNX no navegador) | Serviço Python/servidor, conforme registro da equipe |
|---|---:|---:|
| Confiança | `0,35` | `0,45` informado |
| IoU/NMS | `0,45` | `0,50` informado |
| Classe | `0` (`person`) | `0` (`person`) |

**Nota de conferência:** na versão do serviço Python enviada para análise, a chamada `model.track` não passa explicitamente os argumentos `conf` e `iou`; usa os padrões da biblioteca. Portanto, os valores de `0,45` e `0,50` devem ser confirmados no ambiente efetivamente publicado antes de serem apresentados como parâmetros aplicados nessa versão. O serviço também redimensiona o frame para `640 × 360`; não foi encontrado letterbox `640 × 640` nesse código fornecido.

O Frontend possui rastreamento próprio entre frames. No serviço Python, o código utiliza o modo `track` do Ultralytics com persistência, sem uma classe `SimplePersonTracker` no arquivo `vision.py` analisado.

## 5. Predição de filas

A rota `GET /api/v1/predicoes/filas` reúne as amostras de espera das zonas nos últimos 30 minutos e envia os dados ao endpoint `POST /ai/v1/predicoes/calcular`, com limite de espera configurado em 8 minutos.

O serviço de IA calcula projeções para 5, 10 e 15 minutos, acompanhadas de indicadores de confiança e nível de alerta. Se a URL do serviço remoto não estiver configurada, o Backend possui cálculo local de fallback.

A rota `GET /api/v1/predicoes/gargalos` consulta o alerta disponível no repositório, enquanto `POST /api/v1/predicoes/acionar-fluxo` registra a ação operacional selecionada.

## 6. Persistência e atualizações em tempo real

A configuração de `DATABASE_URL` seleciona o `PostgresDB`, que utiliza PostgreSQL/Supabase e pool de conexões. Sem essa variável, o sistema usa `MemoryDB`, adequado para execução local e testes, mas sem persistência após reinicialização.

As atualizações do Backend são publicadas pelo barramento em memória (`event_bus`) e podem ser consumidas por:

- `GET /api/v1/telemetry/stream` (SSE);
- `WS /api/v1/live/stream` (WebSocket).

## 7. Integração com Google Drive

Os vídeos de demonstração são armazenados fora do repositório. A integração preferencial utiliza `GOOGLE_DRIVE_APPS_SCRIPT_URL`; existe também uma alternativa com `GOOGLE_DRIVE_API_KEY` e `GOOGLE_DRIVE_FOLDER_ID`.

A rota `GET /api/v1/videos` retorna a lista de arquivos de vídeo e um endereço temporário de conteúdo. O endpoint `GET /api/v1/videos/{file_id}/content/{expiracao}/{assinatura}` transmite o arquivo e encaminha o cabeçalho HTTP `Range`, permitindo a navegação no player. O link é assinado com HMAC-SHA256 e tem validade de uma hora.

A tela de vídeos em nuvem lista e reproduz os arquivos. Na versão do Frontend analisada, essa listagem é separada da janela que analisa um arquivo de vídeo local; não há seleção automática do item do Drive para o processamento ONNX.

## 8. Resiliência e modos de operação

Na rota `POST /api/v1/telemetry/frame-analysis`, o Backend trata os seguintes modos:

- `TEMPO_REAL` (`201`): inferência concluída dentro do fluxo normal;
- `FALLBACK_502` (`502`): sensor/câmera offline, com uso do histórico recente da zona quando disponível;
- `MEDIA_MOVEL_504` (`504`): timeout do serviço de IA, com média móvel das leituras dos últimos três minutos;
- `CONTINGENCIA_503` (`503`): serviço de IA indisponível, com estimativa baseada no ritmo de transações/catraca.

Esses modos mantêm a resposta operacional, mas os resultados de contingência são estimativas, não medições diretas de uma câmera.

## 9. Pontos que ainda exigem validação

- Testar o pipeline com gravações de câmeras físicas em ambiente de evento.
- Calibrar os polígonos de fila e estande para o ângulo real de cada câmera.
- Confirmar os parâmetros `conf` e `iou` configurados no serviço remoto em produção.
- Confirmar a instalação de OpenCV, NumPy e Ultralytics no ambiente do microserviço, pois essas bibliotecas não aparecem no `requirements.txt` da versão enviada.
- Distinguir claramente os resultados da inferência YOLO real dos resultados produzidos por `SIMULACAO_OPTICA_BORDA`.
