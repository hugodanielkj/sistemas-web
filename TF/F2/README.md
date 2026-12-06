# Drone Route Optimization System (Fase F2 — Full-Stack)

Sistema Web **full-stack** (back-end e front-end integrados) para otimização de rotas de drones de irrigação, desenvolvido com **Elixir**, **Phoenix**, **Ecto** e **PostgreSQL**, com interface em HTML semântico, CSS puro e JavaScript nativo (Vanilla JS) integrada diretamente ao servidor Phoenix.

**Integrantes:**
- Hygor de Oliveira Souza — 99883
- Hugo Daniel Espindola de Oliveira — 116230
- Lucas Isaque Cabral Pontes — 116213
- André Luiz Vieira de Faria — 106450

---

## Relação e dependência com a pasta `F1`

**Não existe dependência de `F2` com `F1`.** O projeto em `TF/F2` é totalmente **autossuficiente** e executa back-end e front-end juntos a partir de um único servidor Phoenix (`mix phx.server`).

A pasta `../F1` foi mantida no repositório apenas como referência histórica da entrega anterior (protótipo estático com dados de demonstração em memória, sem conexão com banco de dados ou API). Todo o front-end da `F1` já foi incorporado e conectado à API REST dentro de `F2`, sem frameworks de front-end:

| Arquivo original (`F1`) | Arquivo integrado (`F2`) | Rota servida |
| --- | --- | --- |
| `F1/index.html` | `lib/drone_routes_web/controllers/page_html/home.html.heex` | `/` |
| `F1/drones.html` | `lib/drone_routes_web/controllers/page_html/drones.html.heex` | `/drones` |
| `F1/mapas.html` | `lib/drone_routes_web/controllers/page_html/mapas.html.heex` | `/mapas` |
| `F1/missoes.html` | `lib/drone_routes_web/controllers/page_html/missoes.html.heex` | `/missoes` |
| `F1/missao-detalhe.html` | `lib/drone_routes_web/controllers/page_html/missao_detalhe.html.heex` | `/missoes/:id` |
| `F1/css/style.css` | `priv/static/assets/css/app.css` | `/assets/css/app.css` |
| `F1/js/script.js` | `assets/js/app.js` *(gerado em `priv/static/assets/js/app.js`)* | `/assets/js/app.js` |

> Se quiser apenas visualizar o protótipo estático original da `F1` de forma isolada, basta abrir `../F1/index.html` diretamente no navegador (ele não requer Phoenix nem PostgreSQL e não grava dados no back-end).

---

## Funcionalidades

- **Autenticação:** cadastro e login de usuários com senha criptografada (`PBKDF2`) e autenticação via token JWT (`Bearer`).
- **Gestão de drones e mapas:** CRUD completo isolado por usuário autenticado, validação de parâmetros positivos e de unicidade de coordenadas, além de visualização cartesiana em SVG (com suporte a coordenadas negativas).
- **Cálculo de rotas (missões):** otimização determinística dividida em pernas de voo dentro da capacidade de bateria do drone.
- **Reaproveitamento e recálculo:** solicitações repetidas para o mesmo par `(drone, mapa)` reutilizam o resultado salvo; editar um drone ou mapa desativa as missões associadas, que são recalculadas na próxima solicitação.

---

## Pré-requisitos

- **Elixir** (`>= 1.17`) e **Erlang/OTP**
- **PostgreSQL** (`>= 14`) em execução local (`localhost:5432`)

> Não é necessário instalar Node.js nem `npm`: o binário do `esbuild` usado para gerar `priv/static/assets/js/app.js` é baixado automaticamente pelo Mix durante o `mix setup`.

---

## Como instalar e executar

1. **Clone o repositório e acesse a pasta `TF/F2`:**
   ```bash
   git clone https://github.com/hugodanielkj/sistemas-web.git
   cd sistemas-web/TF/F2
   ```
   *(Se já estiver na raiz do repositório clonado, execute apenas `cd TF/F2`.)*

2. **Verifique se o PostgreSQL está ativo e ajuste as credenciais (se necessário):**
   ```bash
   pg_isready -h localhost -p 5432
   ```
   O projeto usa por padrão usuário `postgres`, senha `postgres` e host `localhost` (bancos `drone_routes_dev` e `drone_routes_test`). Caso sua instalação utilize outras credenciais, atualize `config/dev.exs` e `config/test.exs`.

3. **Execute o setup inicial (primeira vez):**
   ```bash
   mix setup
   ```
   Esse comando instala as dependências Elixir (`deps.get`), cria o banco, executa as migrações, popula os dados de demonstração (`priv/repo/seeds.exs`), instala o `esbuild` (`assets.setup`) e compila `assets/js/app.js` (`assets.build`).

4. **Inicie o servidor Phoenix (back-end + front-end):**
   ```bash
   mix phx.server
   ```
   Não é necessário iniciar nenhum servidor separado para o front-end: o próprio Phoenix serve as páginas web e os endpoints JSON em `/api`.

   Caso a porta padrão `4000` já esteja em uso, defina outra porta com `PORT`:
   ```bash
   PORT=4005 mix phx.server
   ```

5. **Acesse no navegador:**
   - Endereço padrão: `http://localhost:4000` (ou `http://localhost:<PORT>`, se alterada no passo anterior).
   - Você pode criar uma nova conta clicando em **Criar conta** ou entrar com o usuário de exemplo criado pelos seeds:
     - **Nome:** `operador`
     - **Senha:** `123456`

---

## Principais rotas

- **Interface Web:** `/`, `/drones`, `/mapas`, `/missoes`, `/missoes/:id`
- **API REST pública:** `POST /api/auth/register`, `POST /api/auth/login`
- **API REST autenticada (`Authorization: Bearer <token>`):**
  - `GET /api/auth/me`
  - `/api/drones` (`GET`, `POST`, `GET /:id`, `PUT/PATCH /:id`, `DELETE /:id`)
  - `/api/maps` (`GET`, `POST`, `GET /:id`, `PUT/PATCH /:id`, `DELETE /:id`)
  - `/api/missions` (`GET`, `POST`, `GET /:id`)

---

## Testes e comandos úteis

- **Executar a suíte de testes automatizados:**
  ```bash
  mix test
  ```
- **Recriar o banco de desenvolvimento e repopular os seeds:**
  ```bash
  mix ecto.reset
  ```
- **Recompilar manualmente o JavaScript do front-end:**
  ```bash
  mix assets.build
  ```
