defmodule RumblWeb.VideoControllerTest do
  use RumblWeb.ConnCase

  test "GET /videos lists all videos", %{conn: conn} do
    conn = get(conn, ~p"/videos")
    body = html_response(conn, 200)
    assert body =~ "Todos os Vídeos"
    assert body =~ "Elixir Conf Keynote"
    assert body =~ "Phoenix 1.8 Features"
  end

  test "GET /videos/:id shows a single video", %{conn: conn} do
    conn = get(conn, ~p"/videos/1")
    body = html_response(conn, 200)
    assert body =~ "Vídeo 1"
    assert body =~ "Elixir Conf Keynote"
  end

  test "GET /videos/:id returns 404 when not found", %{conn: conn} do
    conn = get(conn, ~p"/videos/999")
    assert html_response(conn, 404)
  end
end
