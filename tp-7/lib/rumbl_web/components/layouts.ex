defmodule RumblWeb.Layouts do
  @moduledoc """
  This module holds layouts and related functionality
  used by your application.
  """
  use RumblWeb, :html

  # Embed all files in layouts/* within this module.
  # The default root.html.heex file contains the HTML
  # skeleton of your application, namely HTML headers
  # and other static content.
  embed_templates "layouts/*"

  @doc """
  Renders your app layout.

  This function is typically invoked from every template,
  and it often contains your application menu, sidebar,
  or similar.

  ## Examples

      <Layouts.app flash={@flash}>
        <h1>Content</h1>
      </Layouts.app>

  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :current_user, :map, default: nil

  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <div class="min-h-screen flex flex-col md:flex-row bg-base-100 text-base-content">
      <aside class="w-full md:w-56 bg-slate-900 text-slate-100 flex flex-col shrink-0 border-b md:border-b-0 md:border-r border-slate-800">
        <div class="px-6 py-5 border-b border-slate-800 flex items-center justify-between">
          <.link
            navigate={~p"/"}
            class="text-xl font-bold tracking-tight text-white hover:text-orange-400 transition"
          >
            Rumbl
          </.link>
          <span class="text-xs font-mono text-slate-400">v{Application.spec(:phoenix, :vsn)}</span>
        </div>

        <nav class="flex-1 px-4 py-4 space-y-1">
          <.link
            navigate={~p"/"}
            class="flex items-center gap-3 px-3 py-2 rounded-lg text-sm font-medium text-slate-200 hover:bg-slate-800 hover:text-white transition"
          >
            <.icon name="hero-home" class="size-4" /> Início
          </.link>
          <.link
            navigate={~p"/users"}
            class="flex items-center gap-3 px-3 py-2 rounded-lg text-sm font-medium text-slate-200 hover:bg-slate-800 hover:text-white transition"
          >
            <.icon name="hero-users" class="size-4" /> Usuários
          </.link>
          <.link
            navigate={~p"/videos"}
            class="flex items-center gap-3 px-3 py-2 rounded-lg text-sm font-medium text-slate-200 hover:bg-slate-800 hover:text-white transition"
          >
            <.icon name="hero-video-camera" class="size-4" /> Vídeos
          </.link>
        </nav>

        <div class="px-4 py-4 border-t border-slate-800 flex items-center justify-between">
          <span class="text-xs text-slate-400">INF321 · UFV</span>
          <.theme_toggle />
        </div>
      </aside>

      <div class="flex-1 flex flex-col">
        <header class="px-6 py-4 sm:px-10 lg:px-12 border-b border-base-300 bg-base-100">
          <div class="mx-auto max-w-4xl flex items-center justify-end">
            <nav class="flex items-center gap-4 text-sm font-medium">
              <%= if @current_user do %>
                <span class="font-semibold text-base-content">{@current_user.username}</span>
                <.link
                  href={~p"/sessions/#{@current_user}"}
                  method="delete"
                  class="text-red-600 dark:text-red-400 hover:underline"
                >
                  Log out
                </.link>
              <% else %>
                <.link
                  navigate={~p"/users/new"}
                  class="text-base-content/80 hover:text-primary transition"
                >
                  Register
                </.link>
                <.link
                  navigate={~p"/sessions/new"}
                  class="text-primary hover:underline font-semibold"
                >
                  Log in
                </.link>
              <% end %>
            </nav>
          </div>
        </header>

        <main class="flex-1 px-6 py-8 sm:px-10 lg:px-12">
          <div class="mx-auto max-w-4xl space-y-6">
            {render_slot(@inner_block)}
          </div>
        </main>
      </div>
    </div>

    <.flash_group flash={@flash} />
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title={gettext("We can't find the internet")}
        phx-disconnected={
          show(".phx-client-error #client-error")
          |> JS.remove_attribute("hidden", to: ".phx-client-error #client-error")
        }
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={
          show(".phx-server-error #server-error")
          |> JS.remove_attribute("hidden", to: ".phx-server-error #server-error")
        }
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  @doc """
  Provides dark vs light theme toggle based on themes defined in app.css.

  See <head> in root.html.heex which applies the theme before page load.
  """
  def theme_toggle(assigns) do
    ~H"""
    <div class="card relative flex flex-row items-center border-2 border-base-300 bg-base-300 rounded-full">
      <div class="absolute w-1/3 h-full rounded-full border-1 border-base-200 bg-base-100 brightness-200 left-0 [[data-theme=light]_&]:left-1/3 [[data-theme=dark]_&]:left-2/3 [[data-theme-source=system]_&]:!left-0 transition-[left]" />

      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="system"
      >
        <.icon name="hero-computer-desktop-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>

      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="light"
      >
        <.icon name="hero-sun-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>

      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="dark"
      >
        <.icon name="hero-moon-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>
    </div>
    """
  end
end
