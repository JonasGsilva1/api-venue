# Prompts que precisaram de ajustes e validação do YOLO

Durante o desenvolvimento do Venue Intelligence, a equipe utilizou ferramentas de IA como apoio à implementação e à revisão de funcionalidades. As instruções iniciais precisaram ser detalhadas quando não explicavam suficientemente a integração com a API ou a separação das regiões de fila e estande.

**Nota sobre os registros:** os dois prompts abaixo foram reconstruídos a partir dos problemas técnicos relatados pela equipe. Não são transcrições literais recuperadas do histórico das ferramentas. As datas originais de utilização não foram preservadas no material disponível.

## Exemplo 1 — Integração entre o processamento de vídeo e a API

**Prompt inicial (reconstruído):**

> Preciso integrar o YOLO com a API pra analisar os videos e identificar as pessoas. Depois quero que ele envie os resultados pro Backend pra atualizar as informações do sistema.

**Problema encontrado:**

A instrução era muito abrangente e não explicava exatamente como os resultados deveriam ser enviados. Uma implementação baseada apenas nessa descrição poderia criar uma integração incompatível com os contratos que já existiam na API, por exemplo, tentar enviar o vídeo inteiro quando o fluxo utilizado pelo Frontend envia as coordenadas das pessoas detectadas.

**Ajuste realizado (reconstruído):**

> Veja como está a estrutura atual da API e faça a integração do YOLO considerando o que já existe. Quero que ele faça a detecção das pessoas no vídeo e envie as coordenadas de cada detecção pelo endpoint de análise de frames, sem precisar enviar o arquivo de vídeo inteiro.

**Validação:**

A implementação foi conferida em relação ao contrato de `POST /api/v1/telemetry/frame-analysis` e ao fluxo entre Frontend e Backend. O endpoint recebe coordenadas e dados da leitura; não recebe o conteúdo binário do vídeo. A suíte automatizada do Backend cobre o contrato da rota e cenários de telemetria.

## Exemplo 2 — Contagem de pessoas nas regiões do estande

**Prompt inicial (reconstruído):**

> Faça o YOLO identificar e contar todas as pessoas que aparecem no video, separando quem está na fila e quem está no estande. Preciso que essa contagem continue funcionando durante o video todo.

**Problema encontrado:**

A identificação em cada frame não era suficiente para manter uma contagem estável durante a reprodução. Uma mesma pessoa poderia aparecer em frames consecutivos e ser detectada novamente. Também havia classificações incorretas quando alguém estava próximo da divisão entre fila e estande ou parcialmente encoberto.

**Ajuste realizado (reconstruído):**

> Quero melhorar essa contagem pra não ficar contando a mesma pessoa varias vezes. Use a posição dos pés da pessoa detectada pra verificar se ela está dentro da região da fila ou do estande, e implemente um rastreamento entre os frames pra acompanhar cada pessoa durante o video.

**Validação:**

Foram utilizados vídeos sintéticos gerados por IA para observar as detecções e a separação das regiões. A equipe relatou perdas de detecção em casos de oclusão parcial e dificuldades para separar atendentes de visitantes quando o enquadramento não correspondia aos polígonos configurados. Por isso, a calibração para o ângulo de câmeras físicas continua como etapa futura.

## Validação realizada e limites observados

Não havia gravações reais de eventos presenciais disponíveis nesta etapa. Os testes descritos pela equipe utilizaram vídeos sintéticos gerados por IA, armazenados no Google Drive, além de cenários de referência executados pelo endpoint `POST /api/v1/telemetry/yolo-scan`.

A equipe informou cenários de referência com valores entre 9 e 14 pessoas por frame. Um exemplo de pico considera 6 pessoas na fila e 8 no estande. Esses números são referências de cenários testados/calibrados, não uma medição de acurácia do YOLO nem uma comparação anotada entre pessoas reais e detecções.

O alerta assistido do fluxo de varredura é ativado quando há pelo menos 6 pessoas na fila ou quando o tempo de espera estimado atinge 210 segundos (3 minutos e 30 segundos).

A separação espacial usa polígonos de referência em um frame de `640 × 360`:

- **Fila:** região delimitada aproximadamente por `(330,150)` e `(620,350)`;
- **Estande/balcão:** região delimitada aproximadamente por `(30,80)` e `(320,340)`.

O ponto utilizado para classificar a detecção é a base central da caixa delimitadora: `footX = (x1 + x2) / 2` e `footY = y2`. No código Python analisado, a verificação é feita por `cv2.pointPolygonTest`.

### Limitações identificadas

- Pessoas parcialmente encobertas ou sobrepostas podem não ser detectadas.
- Atendentes atrás do balcão podem ser classificados de forma incorreta dependendo do enquadramento.
- Os polígonos fixos não garantem separação correta em perspectivas diferentes.
- Não foi realizada validação com filmagens reais de operação.
- O endpoint de varredura no servidor pode retornar `SIMULACAO_OPTICA_BORDA` quando o vídeo não está acessível no ambiente do serviço ou quando as bibliotecas/modelo necessários não estão disponíveis.

### Ajustes relatados pela equipe

- Uso da base dos pés da caixa delimitadora para classificar a posição da pessoa.
- Normalização de coordenadas para a escala `0..1000`.
- Rastreamento entre frames no fluxo do navegador e uso do modo `track` no serviço Python quando o modelo real está disponível.
- Ajuste de confiança e NMS no fluxo ONNX do navegador.
- Uso de simulação óptica de contingência quando não é possível executar a inferência real.
- Recalibração dos polígonos prevista para quando houver câmeras físicas instaladas e ângulos definitivos.

Os prompts deste documento são exemplos reconstruídos para registrar o tipo de ajuste realizado. Caso a equipe recupere as conversas originais, o texto poderá ser substituído pelas transcrições e datas efetivas.
