# Análise de Falhas, Limitações e Validação (Backend & IA)

Este documento consolida as principais limitações identificadas nos testes de visão computacional e integração de mídia do **Evento.ai**, os ajustes arquiteturais aplicados no backend/motor de IA e os critérios utilizados para validar o sistema.

---

## 1. Reconhecimento de Cenário e Contagem em Vídeo (Fila vs. Estande)

* **Problema / Falha Identificada:** Até o momento, não houve acesso a gravações reais de eventos para treinamento e calibração, exigindo que os testes fossem conduzidos com vídeos gerados por IA. Nesse contexto, o reconhecimento espacial do cenário não é perfeito: o modelo não atinge precisão absoluta para distinguir quantos atendentes estão operando dentro de um estande de vendas nem o número exato de pessoas aguardando na fila em cenários reais não testados. Nos vídeos gerados por IA, contudo, a detecção aproximou-se melhor do esperado e a aplicação conseguiu contar a quantidade de pessoas na fila.
* **Ajuste Aplicado:**
  * Segmentação espacial por coordenadas normalizadas (`0..1000`) separando explicitamente a zona de atendimento (`ESTANDE`/`BALCAO`) da zona de espera (`FILA`) no endpoint `POST /api/v1/telemetry/yolo-scan`.
  * Implementação de fallback óptico calibrado (`SIMULACAO_OPTICA_BORDA`) para manter a continuidade operacional quando o modelo de visão ou vídeo real não está disponível no ambiente, somado à Matriz de Resiliência HTTP (`502`, `503` e `504`) que estima a fila via histórico recente ou ritmo de catraca/NFC (`resilience.py`).
* **Como foi Validado:** Execução de testes comparativos entre frames de vídeos gerados por IA e cargas simuladas, além da suíte automatizada (`tests/test_ai_service_separado.py`), confirmando que a contagem de fila opera nos vídeos sintéticos e que o backend degrada de forma controlada sem interromper o monitoramento quando o motor remoto falha ou sofre timeout.

---

## 2. Armazenamento e Carregamento Remoto de Vídeos via Google Drive

* **Problema / Limitação Identificada:** Manter arquivos de vídeo armazenados diretamente no repositório Git ou no servidor da aplicação aumentaria significativamente o tamanho do artefato de deploy, tornando o versionamento lento, pesado e pouco prático para testes em diferentes ambientes.
* **Ajuste Aplicado:** Hospedagem dos vídeos de teste em pastas externas no **Google Drive** e integração do backend para listar e consumir os arquivos remotamente (configurado via variáveis de ambiente como `GOOGLE_DRIVE_APPS_SCRIPT_URL`), mantendo o repositório e a instância da API leves e desacoplados dos arquivos de mídia.
* **Como foi Validado:** Testes de listagem e carregamento de vídeos a partir do Google Drive pelo código da aplicação (cobertos também na suíte `tests/test_api_unificada.py`), comprovando que o sistema recupera e processa os vídeos externamente sem exigir armazenamento local pesado.

---

## 3. Resumo dos Limites Atuais Conhecidos

* **Ausência de validação em vídeo real:** As métricas de acurácia de contagem entre fila e equipe de atendimento refletem testes em vídeos gerados por IA e cenários simulados, demandando recalibração de polígonos e limiares quando houver filmagens reais de operação.
* **Dependência de conectividade externa para mídia:** O carregamento dinâmico de vídeos depende da disponibilidade do link/integração com o Google Drive, mitigada localmente pelo modo de simulação óptica de borda.