defmodule Wallaby.Driver.LogCheckerTest do
  use ExUnit.Case, async: false

  alias Wallaby.Driver.LogChecker
  alias Wallaby.Driver.LogStore
  alias Wallaby.Session
  import Wallaby.SettingsTestHelpers

  @session_url "http://localhost/session/log-checker-test"

  defmodule TestDriver do
    def log(_session) do
      send(self(), :log_requested)
      {:ok, [%{"level" => "INFO"}]}
    end

    def parse_log(log) do
      send(self(), {:parsed_log, log})
    end
  end

  setup do
    ensure_setting_is_reset(:wallaby, :js_errors)
    ensure_setting_is_reset(:wallaby, :js_logger)
    on_exit(fn -> LogStore.delete_logs(@session_url) end)
    :ok
  end

  describe "check_logs!/2" do
    test "skips fetching logs when JS errors and logger are disabled" do
      Application.put_env(:wallaby, :js_errors, false)
      Application.put_env(:wallaby, :js_logger, nil)

      assert :result == LogChecker.check_logs!(build_session(), fn -> :result end)
      refute_receive :log_requested
      refute_receive {:parsed_log, _}
      assert LogStore.get_logs(@session_url) == nil
    end

    test "fetches and parses logs when JS errors are enabled" do
      Application.put_env(:wallaby, :js_errors, true)
      Application.put_env(:wallaby, :js_logger, nil)

      assert :result == LogChecker.check_logs!(build_session(), fn -> :result end)
      assert_receive :log_requested
      assert_receive {:parsed_log, %{"level" => "INFO"}}
      assert LogStore.get_logs(@session_url) == [%{"level" => "INFO"}]
    end

    test "fetches and parses logs when JS logger is enabled" do
      Application.put_env(:wallaby, :js_errors, false)
      Application.put_env(:wallaby, :js_logger, :stdio)

      assert :result == LogChecker.check_logs!(build_session(), fn -> :result end)
      assert_receive :log_requested
      assert_receive {:parsed_log, %{"level" => "INFO"}}
      assert LogStore.get_logs(@session_url) == [%{"level" => "INFO"}]
    end
  end

  defp build_session do
    %Session{
      id: "log-checker-test",
      session_url: @session_url,
      url: @session_url,
      driver: TestDriver
    }
  end
end
