defmodule Rumbl.MultimediaTest do
  use ExUnit.Case, async: true

  alias Rumbl.Multimedia
  alias Rumbl.Multimedia.Video

  test "list_videos/0 returns static videos" do
    videos = Multimedia.list_videos()
    assert length(videos) == 2
    assert Enum.all?(videos, &match?(%Video{id: _, title: _, url: _}, &1))
  end

  test "get_video/1 finds video by id" do
    assert %Video{id: "1", title: "Elixir Conf Keynote"} = Multimedia.get_video("1")
    assert %Video{id: "2", title: "Phoenix 1.8 Features"} = Multimedia.get_video(2)
    assert is_nil(Multimedia.get_video("999"))
  end
end
