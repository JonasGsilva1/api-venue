# Integrações de IA, Contratos e Regras de Inferência (Backend & IA)

Este documento descreve como o backend do **Evento.ai** (`api-venue`) integra-se ao serviço de Inteligência Artificial / Visão Computacional (`venue-inteligence-ia`), os contratos de entrada e saída utilizados nas rotas principais e os critérios de inferência, previsão de filas e contingência.

---

## 1. Arquitetura de Integração com o Serviço de IA

* **Comunicação desacoplada via HTTP (`app/services/ai_client.py`):** O backend envia requisições para o serviço remoto de IA (`AI_ENGINE_URL`) autenticadas por cabeçalho (`X-AI-Secret`), respeitando o tempo limite configurado (`AI_TIMEOUT_SEG`).
* **Execução sem serviço remoto configurado:** Quando `AI_ENGINE_URL` não está definida no ambiente, o sistema recorre às rotinas locais (`ai_engine.py`, `yolo_vision.py` e `predicoes.py`) para permitir testes e operação local imediata.
* **Isolamento de falhas (`app/services/resilience.py`):** Falhas de indisponibilidade, *timeout* ou sensores `OFFLINE` são tratadas com respostas estruturadas (`502`, `503` e `504`) e *Graceful Degradation*, evitando a interrupção do fluxo operacional.

---

## 2. Endpoints e Contratos Principais

### Telemetria e Inferência de Lotação / Espera
* **Rota:** `POST /api/v1/telemetry/frame-analysis` e `POST /api/v1/inferencia`
* **Dados de entrada relevantes:** Identificador do ponto de venda/zona (`pdv_id`), estado do sensor (`sensor_status`), coordenadas anônimas `(x, y)` ou contagem de pessoas (`pax_count`), volume recente de transações (`transacoes_pos_ultimos_3m`) e sinalizadores de simulação de falha em testes (`simular_falha_ia`).
* **Saída esperada:** Contagem de pessoas, tempo de espera estimado (em segundos e formatado), densidade por metro quadrado (`densidade_m2`), cor do semáforo (`status_cor`), nível de confiança (`confianca_ia`), lista de anomalias e indicador do modo de leitura (`TEMPO_REAL`, `FALLBACK_502`, `MEDIA_MOVEL_504` ou `CONTINGENCIA_503`).

### Varredura Espacial de Vídeo (`yolo-scan`)
* **Rota:** `POST /api/v1/telemetry/yolo-scan`
* **Dados de entrada relevantes:** Origem do vídeo (`video_origem`), índice do frame (`frame_indice`) e coordenadas ou contagens associadas às zonas de fila e estande.
* **Saída esperada:** Identificação do motor de visão (`motor_visao`, incluindo `SIMULACAO_OPTICA_BORDA` quando operando em modo simulado/calibrado), resolução do frame, frame processado e quantitativos/coordenadas separados entre zona de fila e zona de estande.

### Predição de Gargalos e Filas
* **Rotas:** `GET /api/v1/predicoes/gargalos`, `GET /api/v1/predicoes/filas` e `POST /api/v1/predicoes/acionar-fluxo`
* **Saída esperada:** Projeções de tempo de espera para `5`, `10` e `15` minutos por zona, velocidade de variação, estimativa de minutos até o limite configurado, percentual de confiança, nível de alerta e registro de acionamento operacional.

---

## 3. Regras de Inferência, Semáforo e Contingência

* **Classificação de status (`status_cor`):** Com base no tempo de espera estimado e na densidade da zona, a saída classifica o estado operacional em faixas de alerta (como `VERDE` e níveis superiores de atenção/gargalo).
* **Contingência por sensor offline (`502 FALLBACK_502`):** Utiliza a média histórica recente da zona (janela de 15 minutos) quando o sensor não está `ONLINE`.
* **Contingência por timeout (`504 MEDIA_MOVEL_504`):** Aplica média móvel curta (janela de 3 minutos) quando a inferência excede o tempo limite configurado.
* **Contingência por indisponibilidade do motor (`503 CONTINGENCIA_503`):** Aciona o *Circuit Breaker* (com `Retry-After: 30`) e estima a demanda a partir do ritmo de transações registradas.

---

## 4. Integração de Vídeos para Testes

* Os vídeos utilizados nos testes são armazenados externamente no **Google Drive** e acessados pela aplicação por meio de configuração de ambiente (como `GOOGLE_DRIVE_APPS_SCRIPT_URL`), mantendo o repositório leve e facilitando o acesso compartilhado entre os integrantes do grupo.