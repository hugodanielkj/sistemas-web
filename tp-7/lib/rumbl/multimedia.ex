defmodule Rumbl.Multimedia do
  @moduledoc """
  The Multimedia context.
  """

  alias Rumbl.Multimedia.Video

  def list_videos do
    [
      %Video{
        id: "1",
        title: "Elixir Conf Keynote",
        url: "https://www.youtube.com/@ElixirConf"
      },
      %Video{
        id: "2",
        title: "Phoenix 1.8 Features",
        url: "https://www.phoenixframework.org"
      }
    ]
  end

  def get_video(id) do
    id = to_string(id)
    Enum.find(list_videos(), fn video -> video.id == id end)
  end
end
