defmodule Wallaby.Driver.LogChecker do
  @moduledoc false
  alias Wallaby.Driver.LogStore

  def check_logs!(%{driver: driver} = session, fun) do
    return_value = fun.()

    if logs_enabled?() do
      {:ok, logs} = driver.log(session)

      session.session_url
      |> LogStore.append_logs(logs)
      |> Enum.each(&driver.parse_log/1)
    end

    return_value
  end

  defp logs_enabled? do
    Wallaby.js_errors?() or Wallaby.js_logger() not in [nil, false]
  end
end
