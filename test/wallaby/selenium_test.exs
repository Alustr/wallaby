defmodule Wallaby.SeleniumTest do
  use Wallaby.HttpClientCase, async: true

  alias Wallaby.Element
  alias Wallaby.Selenium
  alias Wallaby.Session
  alias Wallaby.TestSupport.JSONWireProtocolResponses
  alias Wallaby.TestSupport.TestWorkspace

  describe "start_session/1" do
    test "starts a selenium session with remote_url", %{bypass: bypass} do
      remote_url = bypass_url(bypass, "/")
      session_id = "abc123"

      Bypass.expect(bypass, "POST", "/session", fn conn ->
        response = JSONWireProtocolResponses.start_session_response(session_id: session_id)
        send_json_resp(conn, 200, response)
      end)

      assert {:ok, session} = Selenium.start_session(remote_url: remote_url)

      assert session == %Wallaby.Session{
               session_url: remote_url |> URI.merge("session/#{session_id}") |> to_string(),
               url: remote_url |> URI.merge("session/#{session_id}") |> to_string(),
               id: session_id,
               server: :none,
               capabilities: Wallaby.Selenium.default_capabilities(),
               driver: Wallaby.Selenium
             }
    end

    test "raises a RuntimeError on unknown domain" do
      # Trailing dot prevents DNS search domain resolution
      remote_url = "http://does.not.exist-asdf./"

      assert_raise RuntimeError, ~r/:nxdomain/, fn ->
        Selenium.start_session(remote_url: remote_url)
      end
    end

    test "raises a RuntimeError when unable to connect", %{bypass: bypass} do
      remote_url = bypass_url(bypass, "/")

      Bypass.down(bypass)

      assert_raise RuntimeError, ~r/:econnrefused/, fn ->
        Selenium.start_session(remote_url: remote_url)
      end
    end
  end

  describe "end_session/1" do
    test "returns :ok on success", %{bypass: bypass} do
      %Session{id: session_id} =
        session =
        bypass
        |> bypass_url("/")
        |> build_session()

      Bypass.expect_once(bypass, "DELETE", "/session/#{session_id}", fn conn ->
        response = %{"sessionId" => session_id, "value" => nil, "status" => 0}
        send_json_resp(conn, 200, response)
      end)

      assert :ok = Selenium.end_session(session)
    end

    test "returns :ok when unable to connect", %{bypass: bypass} do
      session =
        bypass
        |> bypass_url("/")
        |> build_session()

      Bypass.down(bypass)

      assert :ok = Selenium.end_session(session)
    end
  end

  describe "send_keys/2 with a local file" do
    test "uploads an in-memory zip without leaving zip files in the temp directory", %{
      bypass: bypass
    } do
      path = Path.join(TestWorkspace.mkdir!(), "upload.txt")
      File.write!(path, "hello")
      tmp_zips_before = tmp_zip_files()

      session_id = "abc123"
      session_url = bypass_url(bypass, "/session/#{session_id}")

      element = %Element{
        id: "element1",
        session_url: session_url,
        url: "#{session_url}/element/element1",
        driver: Selenium
      }

      Bypass.expect(bypass, "POST", "/session/#{session_id}/file", fn conn ->
        conn = parse_body(conn)
        assert %{"file" => encoded_zip} = conn.body_params

        assert {:ok, [{~c"upload.txt", "hello"}]} =
                 encoded_zip |> Base.decode64!() |> :zip.unzip([:memory])

        send_json_resp(conn, 200, %{"status" => 0, "value" => "/remote/upload.txt"})
      end)

      Bypass.expect(bypass, "POST", "/session/#{session_id}/element/element1/value", fn conn ->
        send_json_resp(conn, 200, %{"status" => 0, "value" => nil})
      end)

      assert {:ok, nil} = Selenium.send_keys(element, [path])
      assert MapSet.new(tmp_zip_files()) == tmp_zips_before
    end
  end

  defp tmp_zip_files do
    System.tmp_dir!()
    |> Path.join("*.zip")
    |> Path.wildcard()
    |> MapSet.new()
  end

  defp build_session(remote_url) do
    session_id = random_string(24)
    session_url = remote_url |> URI.merge("session/#{session_id}") |> to_string()

    %Wallaby.Session{
      session_url: session_url,
      url: session_url,
      id: session_id,
      driver: Wallaby.Selenium
    }
  end

  defp random_string(length) do
    :crypto.strong_rand_bytes(length) |> Base.url_encode64() |> binary_part(0, length)
  end
end
