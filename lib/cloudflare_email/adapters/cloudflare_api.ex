defmodule CloudflareEmail.Adapters.CloudflareAPI do
  @moduledoc """
  Adapter for the official Cloudflare Email Service API.

  This adapter uses Cloudflare's official Email Service REST API to send
  transactional emails. Note that this service is currently in private beta.

  ## Configuration

      config :cloudflare_email,
        adapter: CloudflareEmail.Adapters.CloudflareAPI,
        account_id: "your-cloudflare-account-id",
        api_token: "your-cloudflare-api-token",
        zone_id: "your-zone-id"  # Optional, for domain-specific sending

  ## Configuration Options

  - `:account_id` - Your Cloudflare account ID (required)
  - `:api_token` - Cloudflare API token with email sending permissions (required)
  - `:zone_id` - Zone ID for domain-specific configuration (optional)
  - `:base_url` - API base URL, defaults to "https://api.cloudflare.com/client/v4"
  - `:timeout` - Request timeout in milliseconds, defaults to 30_000

  ## API Token Permissions

  Your API token needs the following permissions:
  - Email Routing: Edit (for sending emails)
  - Account Settings: Read (for account verification)

  """

  @behaviour CloudflareEmail.Adapter

  alias CloudflareEmail.Email

  @default_base_url "https://api.cloudflare.com/client/v4"
  @default_timeout 30_000

  @impl true
  def deliver(%Email{} = email, config) do
    with {:ok, validated_config} <- validate_and_merge_config(config) do
      url = build_url(validated_config)
      headers = build_headers(validated_config)
      body = build_request_body(email)

      :telemetry.span(
        [:cloudflare_email, :adapter, :cloudflare_api, :request],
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
    account_id = Keyword.get(config, :account_id)
    api_token = Keyword.get(config, :api_token)

    cond do
      is_nil(account_id) or account_id == "" ->
        {:error, {:missing_config, :account_id}}

      is_nil(api_token) or api_token == "" ->
        {:error, {:missing_config, :api_token}}

      true ->
        {:ok,
         [
           account_id: account_id,
           api_token: api_token,
           zone_id: Keyword.get(config, :zone_id),
           base_url: Keyword.get(config, :base_url, @default_base_url),
           timeout: Keyword.get(config, :timeout, @default_timeout)
         ]}
    end
  end

  defp build_url(config) do
    base_url = Keyword.fetch!(config, :base_url)
    account_id = Keyword.fetch!(config, :account_id)

    "#{base_url}/accounts/#{account_id}/email/send"
  end

  defp build_headers(config) do
    api_token = Keyword.fetch!(config, :api_token)

    [
      {"content-type", "application/json"},
      {"authorization", "Bearer #{api_token}"}
    ]
  end

  defp build_request_body(%Email{} = email) do
    # Cloudflare Email API format
    %{
      personalizations: build_personalizations(email),
      from: format_address(email.from),
      subject: email.subject,
      content: build_content(email)
    }
    |> maybe_add_reply_to(email)
    |> maybe_add_attachments(email)
    |> maybe_add_headers(email)
  end

  defp build_personalizations(email) do
    personalization = %{
      to: Enum.map(email.to, &format_address/1)
    }

    personalization =
      if email.cc != [] do
        Map.put(personalization, :cc, Enum.map(email.cc, &format_address/1))
      else
        personalization
      end

    personalization =
      if email.bcc != [] do
        Map.put(personalization, :bcc, Enum.map(email.bcc, &format_address/1))
      else
        personalization
      end

    [personalization]
  end

  defp format_address(%{email: email, name: nil}), do: %{email: email}
  defp format_address(%{email: email, name: name}), do: %{email: email, name: name}

  defp build_content(email) do
    content = []

    content =
      if email.text_body do
        content ++ [%{type: "text/plain", value: email.text_body}]
      else
        content
      end

    content =
      if email.html_body do
        content ++ [%{type: "text/html", value: email.html_body}]
      else
        content
      end

    content
  end

  defp maybe_add_reply_to(body, %{reply_to: nil}), do: body

  defp maybe_add_reply_to(body, %{reply_to: reply_to}) do
    Map.put(body, :reply_to, format_address(reply_to))
  end

  defp maybe_add_attachments(body, %{attachments: []}), do: body

  defp maybe_add_attachments(body, %{attachments: attachments}) do
    formatted =
      Enum.map(attachments, fn att ->
        %{
          filename: att.filename,
          content: Base.encode64(att.content),
          type: att.content_type,
          disposition: "attachment"
        }
      end)

    Map.put(body, :attachments, formatted)
  end

  defp maybe_add_headers(body, %{headers: headers}) when map_size(headers) == 0, do: body

  defp maybe_add_headers(body, %{headers: headers}) do
    Map.put(body, :headers, headers)
  end

  defp make_request(url, headers, body, config) do
    timeout = Keyword.fetch!(config, :timeout)

    case Req.post(url,
           json: body,
           headers: headers,
           receive_timeout: timeout,
           retry: false
         ) do
      {:ok, %Req.Response{status: status, body: %{"success" => true} = response_body}}
      when status in 200..299 ->
        {:ok, response_body}

      {:ok, %Req.Response{status: status, body: %{"errors" => errors}}} ->
        {:error, {:api_error, status, errors}}

      {:ok, %Req.Response{status: status, body: response_body}} ->
        {:error, {:http_error, status, response_body}}

      {:error, %Req.TransportError{reason: reason}} ->
        {:error, {:transport_error, reason}}

      {:error, reason} ->
        {:error, {:request_failed, reason}}
    end
  end
end
