defmodule Wallaby.Driver.LogStoreTest do
  use ExUnit.Case, async: true

  alias Wallaby.Driver.LogStore

  test "appends only new logs for a session" do
    session = unique_session_url()
    log1 = %{"level" => "INFO", "message" => "one"}
    log2 = %{"level" => "INFO", "message" => "two"}
    on_exit(fn -> LogStore.delete_logs(session) end)

    assert [^log1] = LogStore.append_logs(session, [log1])
    assert [^log2] = LogStore.append_logs(session, [log1, log2])
    assert [^log1, ^log2] = LogStore.get_logs(session)
  end

  test "delete_logs/1 removes only the given session's logs" do
    session = unique_session_url()
    other_session = unique_session_url()
    log = %{"level" => "INFO"}
    on_exit(fn -> LogStore.delete_logs(other_session) end)

    LogStore.append_logs(session, [log])
    LogStore.append_logs(other_session, [log])

    assert :ok = LogStore.delete_logs(session)
    assert LogStore.get_logs(session) == nil
    assert LogStore.get_logs(other_session) == [log]
  end

  test "delete_logs/1 ignores nil sessions" do
    assert :ok = LogStore.delete_logs(nil)
  end

  defp unique_session_url do
    "http://localhost/session/log-store-test-#{System.unique_integer([:positive])}"
  end
end
