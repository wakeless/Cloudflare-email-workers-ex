defmodule CloudflareEmail.Adapters.Local do
  @moduledoc """
  Local adapter for development and testing.

  This adapter doesn't actually send emails but instead logs them
  and optionally writes them to files, similar to how Cloudflare's
  Wrangler handles local email development.

  ## Configuration

      config :cloudflare_email,
        adapter: CloudflareEmail.Adapters.Local,
        output_dir: "/tmp/emails",  # Optional
        log_level: :info            # Optional

  ## Configuration Options

  - `:output_dir` - Directory to write email files (optional)
  - `:log_level` - Logger level for email output (default: :info)
  - `:callback` - Optional callback function `(email) -> :ok` for custom handling

  ## Email Files

  When `:output_dir` is configured, emails are written as `.eml` files
  with RFC 5322 format, which can be opened by most email clients.

  """

  @behaviour CloudflareEmail.Adapter

  alias CloudflareEmail.Email

  require Logger

  @impl true
  def deliver(%Email{} = email, config) do
    log_level = Keyword.get(config, :log_level, :info)
    output_dir = Keyword.get(config, :output_dir)
    callback = Keyword.get(config, :callback)

    # Log the email
    log_email(email, log_level)

    # Write to file if output_dir is configured
    file_result =
      if output_dir do
        write_email_file(email, output_dir)
      else
        {:ok, nil}
      end

    # Call callback if provided
    if is_function(callback, 1) do
      callback.(email)
    end

    case file_result do
      {:ok, path} ->
        message_id = generate_message_id()

        {:ok,
         %{
           id: message_id,
           status: "local",
           file: path,
           message: "Email logged locally"
         }}

      {:error, reason} ->
        {:error, {:file_write_error, reason}}
    end
  end

  @impl true
  def validate_config(config) do
    output_dir = Keyword.get(config, :output_dir)

    if output_dir && not File.dir?(output_dir) do
      {:error, {:invalid_output_dir, output_dir}}
    else
      :ok
    end
  end

  defp log_email(email, log_level) do
    from = format_address_for_log(email.from)
    to = email.to |> Enum.map(&format_address_for_log/1) |> Enum.join(", ")

    message = """

    ========== LOCAL EMAIL ==========
    From: #{from}
    To: #{to}
    Subject: #{email.subject}
    #{if email.cc != [], do: "CC: #{email.cc |> Enum.map(&format_address_for_log/1) |> Enum.join(", ")}\n", else: ""}#{if email.bcc != [], do: "BCC: #{email.bcc |> Enum.map(&format_address_for_log/1) |> Enum.join(", ")}\n", else: ""}
    --- Text Body ---
    #{email.text_body || "(none)"}
    #{if email.html_body, do: "\n--- HTML Body ---\n#{email.html_body}", else: ""}
    #{if email.attachments != [], do: "\n--- Attachments ---\n#{format_attachments(email.attachments)}", else: ""}
    =================================
    """

    Logger.log(log_level, message)
  end

  defp format_address_for_log(%{email: email, name: nil}), do: email
  defp format_address_for_log(%{email: email, name: name}), do: "#{name} <#{email}>"

  defp format_attachments(attachments) do
    attachments
    |> Enum.map(fn att ->
      "  - #{att.filename} (#{att.content_type}, #{byte_size(att.content)} bytes)"
    end)
    |> Enum.join("\n")
  end

  defp write_email_file(email, output_dir) do
    File.mkdir_p!(output_dir)

    filename = "#{generate_filename()}.eml"
    path = Path.join(output_dir, filename)

    content = build_eml_content(email)

    case File.write(path, content) do
      :ok -> {:ok, path}
      {:error, reason} -> {:error, reason}
    end
  end

  defp generate_filename do
    timestamp = DateTime.utc_now() |> DateTime.to_unix(:millisecond)
    random = :crypto.strong_rand_bytes(4) |> Base.encode16(case: :lower)
    "email_#{timestamp}_#{random}"
  end

  defp generate_message_id do
    random = :crypto.strong_rand_bytes(16) |> Base.encode16(case: :lower)
    "#{random}@local.cloudflare-email"
  end

  defp build_eml_content(email) do
    date = Calendar.strftime(DateTime.utc_now(), "%a, %d %b %Y %H:%M:%S +0000")
    message_id = generate_message_id()

    headers = [
      "Date: #{date}",
      "Message-ID: <#{message_id}>",
      "From: #{format_address_for_eml(email.from)}",
      "To: #{email.to |> Enum.map(&format_address_for_eml/1) |> Enum.join(", ")}",
      "Subject: #{email.subject}"
    ]

    headers =
      if email.cc != [] do
        headers ++ ["Cc: #{email.cc |> Enum.map(&format_address_for_eml/1) |> Enum.join(", ")}"]
      else
        headers
      end

    headers =
      if email.reply_to do
        headers ++ ["Reply-To: #{format_address_for_eml(email.reply_to)}"]
      else
        headers
      end

    headers =
      Enum.reduce(email.headers, headers, fn {name, value}, acc ->
        acc ++ ["#{name}: #{value}"]
      end)

    headers = headers ++ ["MIME-Version: 1.0"]

    body =
      cond do
        email.text_body && email.html_body ->
          build_multipart_body(email)

        email.html_body ->
          build_html_body(email.html_body)

        true ->
          build_text_body(email.text_body || "")
      end

    Enum.join(headers, "\r\n") <> "\r\n" <> body
  end

  defp format_address_for_eml(%{email: email, name: nil}), do: email
  defp format_address_for_eml(%{email: email, name: name}), do: "\"#{name}\" <#{email}>"

  defp build_text_body(text) do
    """
    Content-Type: text/plain; charset="UTF-8"
    Content-Transfer-Encoding: 7bit

    #{text}
    """
  end

  defp build_html_body(html) do
    """
    Content-Type: text/html; charset="UTF-8"
    Content-Transfer-Encoding: 7bit

    #{html}
    """
  end

  defp build_multipart_body(email) do
    boundary = "----=_Part_#{:crypto.strong_rand_bytes(8) |> Base.encode16()}"

    """
    Content-Type: multipart/alternative; boundary="#{boundary}"

    --#{boundary}
    Content-Type: text/plain; charset="UTF-8"
    Content-Transfer-Encoding: 7bit

    #{email.text_body}

    --#{boundary}
    Content-Type: text/html; charset="UTF-8"
    Content-Transfer-Encoding: 7bit

    #{email.html_body}

    --#{boundary}--
    """
  end
end
