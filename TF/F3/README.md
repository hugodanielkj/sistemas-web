# Drone Route Optimization System (Fase F3 — Revisão Final e Testes)

Sistema Web **full-stack** para otimização determinística de rotas de drones de irrigação, desenvolvido com **Elixir**, **Phoenix**, **Ecto** e **PostgreSQL**, integrado ao front-end em HTML, CSS e JavaScript nativo com gráficos SVG.

**Integrantes:**
- Hygor de Oliveira Souza — 99883
- Hugo Daniel Espindola de Oliveira — 116230
- Lucas Isaque Cabral Pontes — 116213
- André Luiz Vieira de Faria — 106450

---

## O que foi revisado na F3

- **Código e segurança:** extração de `DroneRoutes.Params` (remoção de duplicação de `parse_id`), normalização de `-0.0`/`+0.0` nas coordenadas de mapas, proteção contra condição de corrida na criação de missões, páginas de erro HTML em português e atualização de dependências com correções de segurança (`phoenix`, `phoenix_live_view`, `decimal`, `hpax`).
- **Usabilidade:** correção de condição de corrida no botão **Calcular rota** em `/missoes` (inicia desabilitado até o carregamento da API), tecla `Enter` adicionando ponto sem submeter o mapa antes da hora, bloqueio de duplo clique e atributos de acessibilidade (`role="alert"` / `aria-live="polite"`).
- **Testes:** ampliação dos testes unitários em **ExUnit** (`mix test`) e criação da suíte end-to-end com **Playwright** em `e2e/`.
- **Deploy Web:** adicionado `build.sh` e suporte automático a `RENDER_EXTERNAL_HOSTNAME` em `config/runtime.exs` para publicação no Render.com.

---

## Pré-requisitos

- **Elixir** (`>= 1.17`) e **Erlang/OTP**
- **PostgreSQL** (`>= 14`) em execução local (`localhost:5432`)
- **Node.js** (`>= 18`) — apenas para rodar os testes end-to-end com Playwright

---

## Instalação e Execução

1. **Acesse a pasta `TF/F3`:**
   ```bash
   git clone https://github.com/hugodanielkj/sistemas-web.git
   cd sistemas-web/TF/F3
   ```

2. **Configure o banco de dados (se necessário):**
   O padrão em `config/dev.exs` e `config/test.exs` é usuário `postgres`, senha `postgres` em `localhost`.

3. **Execute o setup inicial e inicie o servidor:**
   ```bash
   mix setup
   mix phx.server
   ```

4. **Acesse no navegador:** `http://localhost:4000`
   - Crie uma conta ou use o usuário de demonstração: **`operador`** / **`123456`**.

---

## Testes Automatizados

### Unitários e de integração (ExUnit)
```bash
mix test
```

### End-to-End no navegador (Playwright)
```bash
cd e2e
npm install
npx playwright install chromium
npm test
```
*(O Playwright inicia automaticamente o servidor Phoenix se ele ainda não estiver rodando na porta `4000`.)*

---

## Deploy no Render.com

1. Conecte o repositório no [Render](https://render.com) criando um banco **PostgreSQL** gratuito e um **Web Service** Elixir:
   - **Root Directory:** `TF/F3`
   - **Build Command:** `./build.sh`
   - **Start Command:** `_build/prod/rel/drone_routes/bin/server`
2. Configure as variáveis de ambiente `DATABASE_URL` (Internal Database URL do Render), `SECRET_KEY_BASE` (`mix phx.gen.secret`) e `JWT_SECRET`.
