defmodule CloudflareEmail.Adapters.LocalTest do
  use ExUnit.Case, async: true

  alias CloudflareEmail.Adapters.Local
  alias CloudflareEmail.Email

  import ExUnit.CaptureLog

  setup do
    email = %Email{
      from: %{email: "sender@example.com", name: "Sender"},
      to: [%{email: "recipient@example.com", name: nil}],
      subject: "Test Subject",
      text_body: "Hello, World!"
    }

    {:ok, email: email}
  end

  describe "deliver/2" do
    test "logs email and returns success", %{email: email} do
      log =
        capture_log(fn ->
          assert {:ok, response} = Local.deliver(email, log_level: :info)
          assert response.status == "local"
          assert is_binary(response.id)
        end)

      assert log =~ "LOCAL EMAIL"
      assert log =~ "sender@example.com"
      assert log =~ "recipient@example.com"
      assert log =~ "Test Subject"
    end

    test "writes email to file when output_dir is set", %{email: email} do
      output_dir = System.tmp_dir!() |> Path.join("cloudflare_email_test_#{:rand.uniform(10000)}")

      try do
        assert {:ok, response} = Local.deliver(email, output_dir: output_dir, log_level: :warning)
        assert response.file =~ output_dir
        assert File.exists?(response.file)

        content = File.read!(response.file)
        assert content =~ "From: \"Sender\" <sender@example.com>"
        assert content =~ "To: recipient@example.com"
        assert content =~ "Subject: Test Subject"
        assert content =~ "Hello, World!"
      after
        File.rm_rf!(output_dir)
      end
    end

    test "calls callback when provided", %{email: email} do
      test_pid = self()

      callback = fn received_email ->
        send(test_pid, {:email_received, received_email})
        :ok
      end

      capture_log(fn ->
        assert {:ok, _} = Local.deliver(email, callback: callback, log_level: :warning)
      end)

      assert_received {:email_received, ^email}
    end

    test "handles email with HTML body", %{email: email} do
      email = %{email | html_body: "<h1>Hello!</h1>"}

      log =
        capture_log(fn ->
          assert {:ok, _} = Local.deliver(email, log_level: :info)
        end)

      assert log =~ "HTML Body"
      assert log =~ "<h1>Hello!</h1>"
    end

    test "handles email with attachments", %{email: email} do
      email = %{
        email
        | attachments: [
            %{filename: "test.pdf", content: "pdf data", content_type: "application/pdf"}
          ]
      }

      log =
        capture_log(fn ->
          assert {:ok, _} = Local.deliver(email, log_level: :info)
        end)

      assert log =~ "Attachments"
      assert log =~ "test.pdf"
    end
  end

  describe "validate_config/1" do
    test "returns :ok for valid config" do
      assert :ok = Local.validate_config([])
    end

    test "returns :ok when output_dir exists" do
      assert :ok = Local.validate_config(output_dir: System.tmp_dir!())
    end

    test "returns error when output_dir doesn't exist" do
      assert {:error, {:invalid_output_dir, _}} =
               Local.validate_config(output_dir: "/nonexistent/path/#{:rand.uniform(10000)}")
    end
  end
end
