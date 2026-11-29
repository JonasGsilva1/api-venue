# Venue Intelligence UI — Evento.ai (Frontend)

Interface web interativa da plataforma **Evento.ai**, responsável pela visualização espacial em tempo real, monitoramento de filas, mapas de calor, indicadores de densidade, reprodução de vídeos do Google Drive e execução de inferência óptica no navegador (*edge/browser*).

---

## Stack Tecnológica e Arquitetura

* **Core:** React 19 + TypeScript + Vite 6
* **Estilização e Animações:** Tailwind CSS v4 (`@tailwindcss/vite`), `lucide-react` e `motion`
* **Visualização Espacial / 3D:** Three.js (`three`)
* **Inferência Local no Navegador (WASM):** ONNX Runtime Web (`onnxruntime-web`) com modelos hospedados em `public/models`
* **Comunicação HTTP & Testes:** Axios e Vitest

### Particularidade Técnica (WebAssembly / ONNX)
O projeto utiliza o script automatizado `scripts/copy-ort-wasm.mjs` (executado via hooks `postinstall`, `dev` e `prebuild` no `package.json`) para copiar os binários `.wasm` do `onnxruntime-web` para a pasta pública, permitindo executar modelos de detecção diretamente no navegador.

---

## Estrutura de Diretórios (`frontend/`)

```text
frontend/
├── docs/              # Documentação técnica específica da interface
├── public/
│   └── models/        # Modelos ONNX utilizados na inferência local (client-side)
├── scripts/
│   └── copy-ort-wasm.mjs  # Script de preparação dos binários WebAssembly
├── src/
│   ├── assets/        # Recursos estáticos e imagens
│   ├── components/    # Componentes de interface e visualização
│   ├── context/       # Gerenciamento de estado global (Context API)
│   ├── hooks/         # Hooks customizados (telemetria, vídeos, estado)
│   ├── services/      # Clientes HTTP (integração com Backend FastAPI)
│   ├── types/         # Tipagens TypeScript dos contratos da API
│   └── utils/         # Funções auxiliares
├── .env.example       # Modelo de variáveis de ambiente
└── package.json       # Dependências e scripts de execução