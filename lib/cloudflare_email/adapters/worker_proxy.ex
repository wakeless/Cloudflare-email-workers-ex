defmodule CloudflareEmail.Adapters.WorkerProxy do
  @moduledoc """
  Adapter for sending emails through a Cloudflare Worker email proxy.

  This adapter works with deployed Cloudflare Workers that act as email
  proxies, such as the one at https://github.com/Sh4yy/cloudflare-email.

  ## Configuration

      config :cloudflare_email,
        adapter: CloudflareEmail.Adapters.WorkerProxy,
        worker_url: "https://your-worker.your-subdomain.workers.dev",
        api_token: "your-secret-token"

  ## Configuration Options

  - `:worker_url` - The URL of your deployed Cloudflare Worker (required)
  - `:api_token` - Authentication token for the worker (required)
  - `:api_path` - API endpoint path, defaults to "/api/email"
  - `:timeout` - Request timeout in milliseconds, defaults to 30_000

  ## Worker Setup

  Your Cloudflare Worker should expose a POST endpoint that accepts JSON
  with the following structure:

      {
        "from": {"email": "sender@example.com", "name": "Sender"},
        "to": [{"email": "recipient@example.com", "name": "Recipient"}],
        "subject": "Email subject",
        "text": "Plain text body",
        "html": "<p>HTML body</p>",
        "cc": [...],
        "bcc": [...],
        "reply_to": {"email": "reply@example.com"},
        "attachments": [{"filename": "file.pdf", "content": "base64...", "content_type": "application/pdf"}]
      }

  """

  @behaviour CloudflareEmail.Adapter

  alias CloudflareEmail.Email

  @default_timeout 30_000
  @default_api_path "/api/email"

  @impl true
  def deliver(%Email{} = email, config) do
    with {:ok, validated_config} <- validate_and_merge_config(config) do
      url = build_url(validated_config)
      headers = build_headers(validated_config)
      body = Email.to_map(email)

      :telemetry.span(
        [:cloudflare_email, :adapter, :worker_proxy, :request],
        %{url: url},
        fn ->
          result = make_request(url, headers, body, validated_config)
          {result, %{url: url, result: result}}
        end
      )
    end
  end

  @impl true
  def validate_config(config) do
    case validate_and_merge_config(config) do
      {:ok, _} -> :ok
      error -> error
    end
  end

  defp validate_and_merge_config(config) do
    worker_url = Keyword.get(config, :worker_url)
    api_token = Keyword.get(config, :api_token)

    cond do
      is_nil(worker_url) or worker_url == "" ->
        {:error, {:missing_config, :worker_url}}

      is_nil(api_token) or api_token == "" ->
        {:error, {:missing_config, :api_token}}

      true ->
        {:ok,
         [
           worker_url: worker_url,
           api_token: api_token,
           api_path: Keyword.get(config, :api_path, @default_api_path),
           timeout: Keyword.get(config, :timeout, @default_timeout)
         ]}
    end
  end

  defp build_url(config) do
    worker_url = Keyword.fetch!(config, :worker_url)
    api_path = Keyword.fetch!(config, :api_path)

    worker_url
    |> String.trim_trailing("/")
    |> Kernel.<>(api_path)
  end

  defp build_headers(config) do
    api_token = Keyword.fetch!(config, :api_token)

    [
      {"content-type", "application/json"},
      {"authorization", "Bearer #{api_token}"}
    ]
  end

  defp make_request(url, headers, body, config) do
    timeout = Keyword.fetch!(config, :timeout)

    case Req.post(url,
           json: body,
           headers: headers,
           receive_timeout: timeout,
           retry: false
         ) do
      {:ok, %Req.Response{status: status, body: response_body}}
      when status in 200..299 ->
        {:ok, normalize_response(response_body)}

      {:ok, %Req.Response{status: status, body: response_body}} ->
        {:error, {:http_error, status, response_body}}

      {:error, %Req.TransportError{reason: reason}} ->
        {:error, {:transport_error, reason}}

      {:error, reason} ->
        {:error, {:request_failed, reason}}
    end
  end

  defp normalize_response(body) when is_map(body), do: body
  defp normalize_response(body) when is_binary(body), do: %{raw: body}
  defp normalize_response(body), do: %{raw: inspect(body)}
end
