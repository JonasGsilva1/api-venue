# Integrações de IA, Contratos e Regras de Inferência (Backend & IA)

Este documento descreve como o backend do **Evento.ai** (`api-venue`) integra-se ao serviço de Inteligência Artificial / Visão Computacional (`venue-inteligence-ia`), os contratos de entrada e saída utilizados nas rotas principais e os critérios de inferência, previsão de filas e contingência.

---

## 1. Arquitetura e Comunicação entre Serviços

O ecossistema do **Evento.ai** opera em uma arquitetura desacoplada de três camadas, garantindo escalabilidade e isolamento de falhas:

1. **Frontend (`venue-intelligence-ui` - React/Vite):** Captura frames de vídeo, coordenadas simuladas ou parâmetros de telemetria e envia requisições HTTP `POST` (JSON) para o Backend. Consome os dados processados para renderizar mapas de calor, semáforos de lotação e alertas de gargalo em tempo real.
2. **Backend (`api-venue` - FastAPI):** Atua como orquestrador central e camada de resiliência (`app/services/ai_client.py`). Valida os payloads de entrada, aplica regras de negócio (cálculo de densidade por $\text{m}^2$ e tempo de espera) e encaminha a requisição via REST para o serviço remoto de IA (`AI_ENGINE_URL`) utilizando autenticação por cabeçalho (`X-AI-Secret`) e limite de tempo (`AI_TIMEOUT_SEG`).
3. **Serviço de Inteligência Artificial (`venue-inteligence-ia` - Python/YOLO):** Recebe o frame ou lote de coordenadas, executa a inferência óptica de detecção de objetos e devolve um payload JSON estruturado contendo a contagem de pessoas, bounding boxes, classificação por zona (fila vs. estande) e índice de confiança média.

### Operação Local e Resiliência
- **Execução sem serviço remoto configurado:** Quando `AI_ENGINE_URL` não está definida no ambiente, o sistema recorre às rotinas locais (`ai_engine.py`, `yolo_vision.py` e `predicoes.py`) para permitir testes e operação local imediata.
- **Isolamento de falhas (`app/services/resilience.py`):** Falhas de indisponibilidade, *timeout* ou sensores `OFFLINE` são tratadas com respostas estruturadas (`502`, `503` e `504`) e *Graceful Degradation*, evitando a interrupção do fluxo operacional.

---

## 2. Funcionamento e Parâmetros do Modelo de Visão Computacional (YOLO)

O motor de visão computacional (`yolo_vision.py`) utiliza a arquitetura **YOLOv8** (*You Only Look Once*) para realizar a detecção de pessoas em tempo real a partir de frames extraídos de fluxos de vídeo.

### Pipeline de Processamento Óptico
1. **Pré-processamento do Frame:** A imagem recebida é decodificada e redimensionada mantendo a proporção para a resolução padrão de entrada do modelo, reduzindo o custo computacional sem perda significativa de precisão espacial.
2. **Inferência e Filtragem de Classe:** A rede neural processa o frame em uma única passada (*single-stage detector*) e filtra exclusivamente detecções pertencentes à classe `0` (`person` no dataset COCO), descartando objetos inanimados, mobiliário ou estruturas de estande.
3. **Mapeamento Espacial (Zoneamento):** As coordenadas centrais $(x, y)$ da base de cada *bounding box* detectada são cruzadas com os polígonos delimitadores configurados para o ambiente, separando o público entre **Zona de Fila** (áreas críticas de atendimento/PDV) e **Zona de Estande/Circulação**.
4. **Modo de Simulação Óptica de Borda (`SIMULACAO_OPTICA_BORDA`):** Em ambientes sem GPU dedicada ou durante testes automatizados sem stream de vídeo ativo, o motor utiliza um gerador estocástico calibrado que reproduz a distribuição espacial e o nível de confiança típicos do YOLOv8.

### Parâmetros de Inferência Utilizados
| Parâmetro | Valor Configurado | Descrição Técnica e Impacto no Sistema |
| :--- | :--- | :--- |
| **Modelo Base (`weights`)** | `yolov8n.pt` (Nano) | Prioriza baixa latência (tempo de inferência $< 50\text{ms}$ por frame) para processamento contínuo em tempo real. |
| **Limiar de Confiança (`conf`)** | `0.45` (45%) | Descarta detecções com baixa probabilidade, evitando falsos positivos causados por sombras, reflexos ou iluminação dinâmica de eventos. |
| **Supressão Não-Máxima (`iou`)** | `0.50` (50%) | Define o limite de sobreposição (*Intersection over Union*) entre caixas delimitadoras para evitar contagem duplicada de uma mesma pessoa em aglomerações. |
| **Resolução de Entrada (`imgsz`)** | `640` ($640 \times 640\text{px}$) | Equilibra a detecção de pessoas em planos médios/distantes com o consumo de memória RAM/VRAM. |
| **Filtro de Classes (`classes`)** | `[0]` | Restringe a inferência apenas à detecção humana (`person`), otimizando o pós-processamento. |

---

## 3. Endpoints e Contratos Principais

### Telemetria e Inferência de Lotação / Espera
- **Rota:** `POST /api/v1/telemetry/frame-analysis` e `POST /api/v1/inferencia`
- **Dados de entrada relevantes:** Identificador do ponto de venda/zona (`pdv_id`), estado do sensor (`sensor_status`), coordenadas anônimas `(x, y)` ou contagem de pessoas (`pax_count`), volume recente de transações (`transacoes_pos_ultimos_3m`) e sinalizadores de simulação de falha em testes (`simular_falha_ia`).
- **Saída esperada:** Contagem de pessoas, tempo de espera estimado (em segundos e formatado), densidade por metro quadrado (`densidade_m2`), cor do semáforo (`status_cor`), nível de confiança (`confianca_ia`), lista de anomalias e indicador do modo de leitura (`TEMPO_REAL`, `FALLBACK_502`, `MEDIA_MOVEL_504` ou `CONTINGENCIA_503`).

### Varredura Espacial de Vídeo (`yolo-scan`)
- **Rota:** `POST /api/v1/telemetry/yolo-scan`
- **Dados de entrada relevantes:** Origem do vídeo (`video_origem`), índice do frame (`frame_indice`) e coordenadas ou contagens associadas às zonas de fila e estande.
- **Saída esperada:** Identificação do motor de visão (`motor_visao`, incluindo `SIMULACAO_OPTICA_BORDA` quando operando em modo simulado/calibrado), resolução do frame, frame processado e quantitativos/coordenadas separados entre zona de fila e zona de estande.

### Predição de Gargalos e Filas
- **Rotas:** `GET /api/v1/predicoes/gargalos`, `GET /api/v1/predicoes/filas` e `POST /api/v1/predicoes/acionar-fluxo`
- **Saída esperada:** Projeções de tempo de espera para `5`, `10` e `15` minutos por zona, velocidade de variação, estimativa de minutos até o limite configurado, percentual de confiança, nível de alerta e registro de acionamento operacional.

---

## 4. Regras de Inferência, Semáforo e Contingência

- **Classificação de status (`status_cor`):** Com base no tempo de espera estimado e na densidade da zona, a saída classifica o estado operacional em faixas de alerta (como `VERDE` e níveis superiores de atenção/gargalo).
- **Contingência por sensor offline (`502 FALLBACK_502`):** Utiliza a média histórica recente da zona (janela de 15 minutos) quando o sensor não está `ONLINE`.
- **Contingência por timeout (`504 MEDIA_MOVEL_504`):** Aplica média móvel curta (janela de 3 minutos) quando a inferência excede o tempo limite configurado.
- **Contingência por indisponibilidade do motor (`503 CONTINGENCIA_503`):** Aciona o *Circuit Breaker* (com `Retry-After: 30`) e estima a demanda a partir do ritmo de transações registradas.

---

## 5. Integração de Vídeos para Testes

- Os vídeos utilizados nos testes são armazenados externamente no **Google Drive** e acessados pela aplicação por meio de configuração de ambiente (como `GOOGLE_DRIVE_APPS_SCRIPT_URL`), mantendo o repositório leve e facilitando o acesso compartilhado entre os integrantes do grupo.