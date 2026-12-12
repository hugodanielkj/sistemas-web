defmodule DroneRoutesWeb.PageHTML do
  @moduledoc """
  HTML module and reusable UI components for the integrated web pages.
  """

  use DroneRoutesWeb, :html

  embed_templates "page_html/*"

  @doc """
  Renders the shared authenticated navigation header, main content slot,
  and footer for application screens.
  """
  attr :active_nav, :atom, required: true
  slot :inner_block, required: true

  def app_shell(assigns) do
    ~H"""
    <header>
      <h1>Rotas para Drones de Irrigação</h1>

      <div class="cabecalho-direita">
        <span id="usuario-logado" class="usuario-ativo"></span>
        <nav aria-label="Menu principal">
          <ul>
            <li>
              <a href={~p"/drones"} aria-current={if @active_nav == :drones, do: "page"}>
                Drones
              </a>
            </li>

            <li>
              <a href={~p"/mapas"} aria-current={if @active_nav == :mapas, do: "page"}>
                Mapas
              </a>
            </li>

            <li>
              <a href={~p"/missoes"} aria-current={if @active_nav == :missoes, do: "page"}>
                Missões
              </a>
            </li>

            <li>
              <a href={~p"/"} id="link-sair">Sair</a>
            </li>
          </ul>
        </nav>
      </div>
    </header>

    <main>
      {render_slot(@inner_block)}
    </main>

    <footer>
      <p>Projeto de Desenvolvimento Web - Fase F3 (Elixir + Phoenix + PostgreSQL)</p>
    </footer>
    """
  end
end
