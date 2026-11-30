# Roteiro de apresentação, custos e equipe

Este documento reúne informações para a apresentação do Venue Intelligence e registra a estrutura de custos e a divisão de responsabilidades informadas pela equipe.

## 1. Roteiro de apresentação (10 minutos)

### 1.1 Problema e proposta

Em eventos, filas e pontos de concentração de público podem crescer sem que a equipe operacional perceba a tempo. O Venue Intelligence foi desenvolvido para acompanhar zonas de um evento, apresentar indicadores de ocupação e espera e apoiar decisões sobre o direcionamento da equipe.

### 1.2 Demonstração sugerida

1. Apresentar o dashboard e o mapa da arena.
2. Mostrar as zonas e os indicadores de telemetria.
3. Abrir a área de vídeos em nuvem e reproduzir um vídeo de teste armazenado no Google Drive.
4. Demonstrar a janela de análise de vídeo, com a seleção do arquivo local e a execução do YOLOv8n ONNX no navegador.
5. Mostrar a separação das regiões de fila e estande, as coordenadas enviadas ao Backend e a atualização dos indicadores.
6. Apresentar a aba de predições e a ação operacional sugerida.

Na demonstração, é importante explicar que a listagem/reprodução do Google Drive e a janela de análise local são fluxos separados nesta versão: a seleção de um item na lista em nuvem não o envia automaticamente ao processamento YOLO.

### 1.3 Ferramentas e serviços de IA

- **YOLOv8n:** modelo de visão computacional utilizado para detectar pessoas. No fluxo principal da janela de análise, é executado no navegador por ONNX Runtime Web.
- **ONNX Runtime Web:** executa o modelo no dispositivo do operador, tentando WebGPU e utilizando WASM como alternativa conforme a disponibilidade do navegador.
- **Serviço Python de IA:** recebe requisições do Backend para inferência de indicadores, varredura de frame e predição de filas. Quando a execução real do modelo não está disponível, o código pode recorrer à simulação óptica.
- **Regressão linear:** utilizada pelo serviço de IA para projetar a tendência de espera com base nas amostras recebidas.
- **Ferramentas generativas usadas no desenvolvimento:** [PREENCHER COM AS FERRAMENTAS E USOS CONFIRMADOS PELA EQUIPE].

## 2. Custos e viabilidade econômica

Os valores abaixo correspondem ao cenário atual informado pela equipe, com utilização de planos gratuitos. Não representam garantia de custo zero em uma operação de maior escala nem incluem eventuais limites, indisponibilidades ou mudanças de política dos provedores.

| Componente | Serviço e configuração informados | Custo atual informado |
|---|---|---:|
| Backend | Render, Web Service, plano Free | R$ 0,00 |
| Banco de dados | PostgreSQL gerenciado no Supabase, plano Free | R$ 0,00 |
| Frontend | Render, Static Site, plano Free | R$ 0,00 |
| Vídeos de teste | Google Drive, conta gratuita, com listagem/streaming via Google Apps Script Web App | R$ 0,00 |
| Serviço separado de IA | Render, plano Free | R$ 0,00 |
| Inferência YOLO no navegador | ONNX Runtime Web, usando recursos do dispositivo do operador | R$ 0,00 em cobrança de serviço externo |
| APIs externas pagas de IA/GPU | Não utilizadas no cenário informado | R$ 0,00 |

### 2.1 Banco de dados

O Backend utiliza PostgreSQL gerenciado pelo Supabase, conectado por `DATABASE_URL`. A equipe informou o uso do Transaction Pooler do Supabase na porta `6543`, com SSL obrigatório. A aplicação normaliza a URL e aplica `sslmode=require` para hosts Supabase quando o parâmetro não está presente.

### 2.2 Armazenamento e transmissão de vídeos

Os vídeos de teste ficam em uma pasta do Google Drive. O Backend consulta um Google Apps Script Web App configurado por `GOOGLE_DRIVE_APPS_SCRIPT_URL` para obter a lista de arquivos e os endereços de download. A API gera links temporários assinados com HMAC-SHA256 e faz streaming com suporte ao cabeçalho `Range`.

Essa estratégia evita manter os arquivos `.mp4` nos repositórios Git ou dentro do pacote de deploy. O custo atual informado para a conta do Drive e para o Apps Script é R$ 0,00.

### 2.3 Processamento de IA

A inferência principal do YOLOv8n é executada no navegador do operador. O processamento utiliza os recursos do próprio dispositivo e não exige GPU dedicada paga no servidor. O Backend recebe coordenadas normalizadas, em vez de receber o arquivo de vídeo nessa etapa.

O microserviço separado de IA está hospedado no Render Free e realiza os cálculos de indicadores e projeções. Para a varredura no servidor, o código tenta executar YOLO quando o arquivo e as dependências estão disponíveis; caso contrário, pode utilizar `SIMULACAO_OPTICA_BORDA`.

### 2.4 Trade-offs e viabilidade

A arquitetura atual reduz o desembolso financeiro porque utiliza planos gratuitos, armazenamento externo e inferência no dispositivo do operador. Em contrapartida, existem limites de recursos e disponibilidade dos planos Free, dependência de conectividade e variação de desempenho conforme o hardware e o navegador utilizados.

Para uma operação em escala de produção, a equipe precisaria revisar os limites dos provedores, estimar o volume de vídeos e acessos simultâneos, avaliar a necessidade de planos pagos e testar o processamento com câmeras reais. O custo de processamento no navegador também representa consumo de CPU/GPU, memória e energia do equipamento do operador, embora não gere cobrança de API no cenário descrito.

**Total financeiro atual informado:** R$ 0,00, considerando os serviços e planos citados pela equipe.

## 3. Qualidade, build e lint do Frontend

A equipe disponibilizou um relatório de execução realizado em 30/11/2026, na branch `main`, commit `7d87fc2` (merge do PR #25). A execução ocorreu em ambiente Linux de análise, com Node `22.23.5`, npm `10.9.9`, TypeScript `6.0.3`, Vite `6.4.5` e Oxlint `1.90.0`.

| Verificação | Resultado do relatório |
|---|---|
| `npm run lint` | Concluído, 0 erros e 21 avisos, 41 arquivos analisados |
| `tsc -b` | Concluído, sem erros de tipo |
| `npm run build` | Concluído, 2.057 módulos processados |
| Testes automatizados do Frontend | Não há script de teste nem arquivos de teste no repositório analisado |

O relatório também registra aviso do Vite sobre chunks JavaScript maiores que 500 kB e `dist/` com cerca de 130 MB, principalmente pelos arquivos do ONNX Runtime e modelos usados na análise de vídeo. A execução comprova a conclusão do build nesse ambiente; não comprova, por si só, o funcionamento em produção ou a comunicação ponta a ponta com a API.

## 4. Limites, qualidade e aprendizados

- Os testes visuais relatados foram realizados com vídeos sintéticos gerados por IA; não houve filmagens reais de eventos presenciais nesta etapa.
- Oclusões e sobreposição de pessoas podem causar falsos negativos.
- A separação entre fila e estande depende da perspectiva do vídeo e da calibração dos polígonos.
- A execução do YOLO no navegador depende do desempenho e dos recursos do dispositivo do operador.
- O fluxo de varredura no servidor pode operar em modo de simulação quando o vídeo ou as dependências de visão não estão disponíveis.
- Os modos de contingência do Backend fornecem estimativas e precisam ser identificados como estimativas no painel.
- A suíte automatizada do Backend cobre contratos, rotas, repositório e cenários de resiliência; ela não substitui a validação visual de detecção de pessoas.

## 5. Evoluções futuras

- Recalibrar os polígonos de fila e estande para câmeras físicas e posições definitivas.
- Realizar testes com vídeos reais de eventos, com contagem manual de referência para comparar as detecções.
- Registrar métricas quantitativas de falsos positivos, falsos negativos e estabilidade do rastreamento.
- Avaliar carregamento do módulo de vídeo e da Arena 3D sob demanda para reduzir o tamanho do JavaScript inicial.
- Criar testes automatizados para funções de cálculo do Frontend.
- Avaliar os limites dos planos gratuitos e os custos de operação em escala.

## 6. Equipe e responsabilidades

A tabela abaixo consolida os nomes completos e as funções informadas pelos integrantes.

| Integrante | Responsabilidade no projeto |
|---|---|
| Débora Evelly Frazão da Silva | Organização dos slides e materiais de apresentação. |
| Jonas Gabriel Silva | Desenvolvimento Backend, arquitetura da API (`api-venue`) e integração dos serviços. |
| Luíza de Deus Araújo | Liderança do Frontend, estrutura da aplicação, Arena 3D e mapa de calor. |
| Hugo Henrique Gomes Cavalcanti | Desenvolvimento Frontend, telemetria das câmeras, módulo de público e integração. |
| Guilherme Henrique Alves Medeiros | Desenvolvimento Frontend, base da Arena 3D e apresentação do projeto. |
| Luiz Fernando Gervásio da Silva | Desenvolvimento Frontend, balcão/estoque e ajustes de escopo. |
| Edson Ricardo dos Santos | Desenvolvimento Backend, integrações de IA e parâmetros do YOLO. |
| Pedro Hanry Alves do Nascimento | Desenvolvimento Backend e integração de vídeos. |
| Pedro Paulo de Assis Soares | Banco de dados e gestão da equipe. |
| João Victor Laurentino da Silva | Desenvolvimento Backend e gestão da documentação do projeto. |
