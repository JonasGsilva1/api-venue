# Roteiro de Apresentação e Considerações de Custos (Backend & IA)

Este documento reúne um roteiro objetivo para apresentação técnica do **Evento.ai** (com foco no Backend e na integração de IA) e os pontos centrais de custo e escalabilidade observados na arquitetura do projeto.

---

## 1. Roteiro de Apresentação Técnica (Backend & IA)

### Abertura — O Problema e a Visão do Evento.ai
* Em grandes eventos, filas e gargalos em pontos de venda ou acesso costumam ser percebidos tarde demais.
* O **Evento.ai** monitora o fluxo de público e o ritmo operacional para antecipar gargalos, classificar o estado das zonas e apoiar decisões rápidas da equipe.

### Arquitetura em Três Repositórios e Desacoplamento
* O ecossistema é dividido em três repositórios independentes:
  * **Backend (`api-venue`):** API em FastAPI responsável por telemetria, persistência, predições, resiliência e integração de mídia.
  * **Motor de IA (`venue-inteligence-ia`):** Serviço desacoplado voltado à análise espacial/visão computacional e projeção de filas.
  * **Frontend (`venue-intelligence-ui`):** Interface web de visualização do mapa, indicadores e ações operacionais.
* A comunicação entre backend e IA ocorre via HTTP com autenticação por cabeçalho (`X-AI-Secret`) e limite de tempo (`AI_TIMEOUT_SEG`), permitindo que o sistema continue operando mesmo quando o serviço remoto está indisponível ou lento.

### Resiliência e Contingência (`502`, `503` e `504`)
* O backend implementa estratégias de *Graceful Degradation* para evitar falhas em cascata:
  * **Sensores offline (`502`):** apoia-se em histórico recente da zona.
  * **Timeout na inferência (`504`):** recorre a média móvel de curto prazo.
  * **Indisponibilidade do motor de IA (`503`):** aciona proteção de circuito (*Circuit Breaker*) e estima a fila pelo ritmo de transações.

### Validação, Limitações e Gestão de Mídia
* Até o momento, os testes foram realizados com vídeos gerados por IA e simulações (sem gravação real de evento), apresentando precisão parcial entre fila e atendimento, mas com contagem de fila mais próxima nos vídeos gerados por IA.
* Os vídeos de teste ficam no **Google Drive** e são acessados pelo código via configuração externa, mantendo o repositório e o deploy leves.

---

## 2. Considerações de Custos e Escala

* **Armazenamento de vídeos:** Manter vídeos pesados fora do repositório (no Google Drive) reduz o custo e o tempo de build/deploy do backend e evita inflar o histórico do Git.
* **Execução local e em nuvem:** O suporte a execução local com fallback em memória e a possibilidade de conectar a banco gerenciado (`DATABASE_URL`, como PostgreSQL/Supabase) permitem iniciar testes com baixo custo e escalar conforme a necessidade.
* **Processamento de IA e visão computacional:** O custo computacional tende a crescer conforme a resolução do vídeo, a taxa de quadros analisados e a quantidade de câmeras/zonas simultâneas — reforçando a importância de limites de *timeout*, *fallback* local e validação em cenários reais antes de expandir para produção em larga escala.