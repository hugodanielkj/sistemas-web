# Rumbl — TP 7 (Unidade 4.3: Persistência com Ecto)

Continuação do `tp-backend`, agora com os usuários salvos no PostgreSQL.

## Como rodar

```bash
mix setup            # deps, cria o banco, roda a migração e o seeds
mix phx.server       # http://localhost:4000/users
mix test             # 31 testes
```

## O que foi feito

- Migração `create_users` e schema `Rumbl.Accounts.User` com `changeset/2`.
- Contexto `Rumbl.Accounts` usando `Repo` (`list_users`, `get_user!`, `create_user`, `update_user`, `delete_user`, `change_user`).
- **Parte 1:** `validate_format(:username, ~r/^[a-zA-Z0-9_]+$/)` no changeset.
- **Parte 2:** formulário `/users/new` mostra o erro de formato (ex.: `jose valim`).
- **Parte 3:** editar (`/users/:id/edit`, `PUT /users/:id` → `Repo.update/1`) e deletar (`DELETE /users/:id` → `Repo.delete/1`), com links View / Edit / Delete na listagem.
