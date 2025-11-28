defmodule CloudflareEmail.DeliveryError do
  @moduledoc """
  Exception raised when email delivery fails.

  This exception is raised by `CloudflareEmail.deliver!/2` when the
  delivery fails for any reason.

  ## Fields

  - `:reason` - The underlying error reason
  - `:message` - Human-readable error message

  ## Examples

      try do
        CloudflareEmail.deliver!(email)
      rescue
        e in CloudflareEmail.DeliveryError ->
          Logger.error("Email delivery failed: \#{e.message}")
      end

  """

  defexception [:reason, :message]

  @impl true
  def exception(opts) do
    reason = Keyword.fetch!(opts, :reason)
    message = format_message(reason)

    %__MODULE__{
      reason: reason,
      message: message
    }
  end

  defp format_message(:missing_from) do
    "Email must have a 'from' address"
  end

  defp format_message(:missing_to) do
    "Email must have at least one recipient"
  end

  defp format_message(:missing_subject) do
    "Email must have a subject"
  end

  defp format_message(:missing_body) do
    "Email must have either a text or HTML body"
  end

  defp format_message({:missing_config, key}) do
    "Missing required configuration: #{key}"
  end

  defp format_message({:http_error, status, body}) do
    "HTTP error #{status}: #{inspect(body)}"
  end

  defp format_message({:api_error, status, errors}) do
    error_messages = errors |> Enum.map(& &1["message"]) |> Enum.join(", ")
    "API error #{status}: #{error_messages}"
  end

  defp format_message({:transport_error, reason}) do
    "Transport error: #{inspect(reason)}"
  end

  defp format_message({:request_failed, reason}) do
    "Request failed: #{inspect(reason)}"
  end

  defp format_message({:file_write_error, reason}) do
    "Failed to write email file: #{inspect(reason)}"
  end

  defp format_message({:invalid_output_dir, dir}) do
    "Invalid output directory: #{dir}"
  end

  defp format_message(reason) do
    "Delivery failed: #{inspect(reason)}"
  end
end
