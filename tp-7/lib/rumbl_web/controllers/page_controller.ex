defmodule RumblWeb.PageController do
  use RumblWeb, :controller

  def home(conn, _params) do
    render(conn, :home, current_user: conn.assigns.current_user)
  end
end
