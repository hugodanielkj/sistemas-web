defmodule RumblWeb.UserHTML do
  use RumblWeb, :html

  embed_templates "user_html/*"

  alias Rumbl.Accounts

  def first_name(%Accounts.User{name: name}) do
    name
    |> String.split(" ")
    |> Enum.at(0)
  end

  @doc """
  Formulário compartilhado entre new e edit.
  """
  attr :changeset, Ecto.Changeset, required: true
  attr :action, :string, required: true
  attr :submit_label, :string, required: true
  attr :show_password, :boolean, default: false

  def user_form(assigns) do
    ~H"""
    <div :if={@changeset.action} class="alert alert-error">
      <p>Oops, something went wrong! Please check errors.</p>
    </div>

    <.form :let={f} for={@changeset} action={@action}>
      <div>
        <.input field={f[:name]} type="text" placeholder="Name" />
      </div>
      <div>
        <.input field={f[:username]} type="text" placeholder="Username" />
      </div>
      <div :if={@show_password}>
        <.input field={f[:password]} type="password" placeholder="Password" />
      </div>
      <div>
        <.button variant="primary">{@submit_label}</.button>
      </div>
    </.form>
    """
  end
end
