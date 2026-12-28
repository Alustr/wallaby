defmodule Wallaby.Chrome.Chromedriver.ReadinessChecker do
  @moduledoc false

  @type url :: String.t()
  @default_request_opts [hackney: [pool: :wallaby_pool]]

  @spec wait_until_ready(url, non_neg_integer()) :: :ok
  def wait_until_ready(base_url, delay \\ 200)
      when is_binary(base_url) and is_integer(delay) and delay >= 0 do
    if ready?(base_url) do
      :ok
    else
      Process.sleep(delay)
      wait_until_ready(base_url, delay)
    end
  end

  @spec ready?(url) :: boolean
  def ready?(base_url) when is_binary(base_url) do
    url = String.trim_trailing(base_url, "/") <> "/status"

    case HTTPoison.get(url, [{"Accept", "application/json"}], request_opts()) do
      {:ok, %HTTPoison.Response{status_code: 200, body: body}} ->
        case Jason.decode(body) do
          {:ok, %{"value" => %{"ready" => true}}} -> true
          _ -> false
        end

      _ ->
        false
    end
  end

  defp request_opts do
    Application.get_env(:wallaby, :hackney_options, @default_request_opts)
  end
end
