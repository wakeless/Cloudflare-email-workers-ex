defmodule CloudflareEmail do
  @moduledoc """
  Elixir client for Cloudflare Email Workers.

  CloudflareEmail provides a simple and flexible API for sending transactional
  emails through Cloudflare's email infrastructure. It supports multiple adapters
  for different Cloudflare email solutions.

  ## Quick Start

      # Configure in config/config.exs
      config :cloudflare_email,
        adapter: CloudflareEmail.Adapters.WorkerProxy,
        worker_url: "https://your-worker.your-subdomain.workers.dev",
        api_token: "your-secret-token"

      # Send an email
      CloudflareEmail.new()
      |> CloudflareEmail.from("sender@yourdomain.com")
      |> CloudflareEmail.to("recipient@example.com")
      |> CloudflareEmail.subject("Hello from Cloudflare!")
      |> CloudflareEmail.text_body("This is a test email.")
      |> CloudflareEmail.deliver()

  ## Adapters

  CloudflareEmail supports multiple adapters:

  - `CloudflareEmail.Adapters.WorkerProxy` - For deployed Cloudflare Worker email proxies
  - `CloudflareEmail.Adapters.CloudflareAPI` - For the official Cloudflare Email Service API
  - `CloudflareEmail.Adapters.Local` - For local development and testing

  ## Configuration Options

  - `:adapter` - The adapter module to use (required)
  - `:worker_url` - URL of your Cloudflare Worker (for WorkerProxy adapter)
  - `:api_token` - Authentication token
  - `:account_id` - Cloudflare account ID (for CloudflareAPI adapter)
  - `:default_from` - Default sender address
  """

  alias CloudflareEmail.Email

  @type email :: Email.t()
  @type delivery_result :: {:ok, map()} | {:error, term()}

  @doc """
  Creates a new empty email.

  ## Examples

      iex> CloudflareEmail.new()
      %CloudflareEmail.Email{...}

  """
  @spec new() :: email()
  def new do
    Email.new()
  end

  @doc """
  Sets the sender address.

  ## Examples

      CloudflareEmail.new()
      |> CloudflareEmail.from("sender@example.com")

      CloudflareEmail.new()
      |> CloudflareEmail.from({"John Doe", "john@example.com"})

  """
  @spec from(email(), Email.address()) :: email()
  def from(email, address) do
    Email.from(email, address)
  end

  @doc """
  Adds a recipient to the email.

  Can be called multiple times to add multiple recipients.

  ## Examples

      CloudflareEmail.new()
      |> CloudflareEmail.to("recipient@example.com")
      |> CloudflareEmail.to({"Jane Doe", "jane@example.com"})

  """
  @spec to(email(), Email.address()) :: email()
  def to(email, address) do
    Email.to(email, address)
  end

  @doc """
  Adds a CC recipient to the email.

  ## Examples

      CloudflareEmail.new()
      |> CloudflareEmail.cc("cc@example.com")

  """
  @spec cc(email(), Email.address()) :: email()
  def cc(email, address) do
    Email.cc(email, address)
  end

  @doc """
  Adds a BCC recipient to the email.

  ## Examples

      CloudflareEmail.new()
      |> CloudflareEmail.bcc("bcc@example.com")

  """
  @spec bcc(email(), Email.address()) :: email()
  def bcc(email, address) do
    Email.bcc(email, address)
  end

  @doc """
  Sets the reply-to address.

  ## Examples

      CloudflareEmail.new()
      |> CloudflareEmail.reply_to("replies@example.com")

  """
  @spec reply_to(email(), Email.address()) :: email()
  def reply_to(email, address) do
    Email.reply_to(email, address)
  end

  @doc """
  Sets the email subject.

  ## Examples

      CloudflareEmail.new()
      |> CloudflareEmail.subject("Welcome to our service!")

  """
  @spec subject(email(), String.t()) :: email()
  def subject(email, subject) do
    Email.subject(email, subject)
  end

  @doc """
  Sets the plain text body.

  ## Examples

      CloudflareEmail.new()
      |> CloudflareEmail.text_body("Hello, this is plain text.")

  """
  @spec text_body(email(), String.t()) :: email()
  def text_body(email, body) do
    Email.text_body(email, body)
  end

  @doc """
  Sets the HTML body.

  ## Examples

      CloudflareEmail.new()
      |> CloudflareEmail.html_body("<h1>Hello!</h1><p>This is HTML.</p>")

  """
  @spec html_body(email(), String.t()) :: email()
  def html_body(email, body) do
    Email.html_body(email, body)
  end

  @doc """
  Adds an attachment to the email.

  ## Examples

      CloudflareEmail.new()
      |> CloudflareEmail.attachment("report.pdf", pdf_binary, "application/pdf")

  """
  @spec attachment(email(), String.t(), binary(), String.t()) :: email()
  def attachment(email, filename, content, content_type) do
    Email.attachment(email, filename, content, content_type)
  end

  @doc """
  Adds custom headers to the email.

  ## Examples

      CloudflareEmail.new()
      |> CloudflareEmail.header("X-Custom-Header", "value")

  """
  @spec header(email(), String.t(), String.t()) :: email()
  def header(email, name, value) do
    Email.header(email, name, value)
  end

  @doc """
  Delivers the email using the configured adapter.

  ## Options

  - `:adapter` - Override the default adapter
  - `:config` - Override adapter configuration

  ## Examples

      {:ok, response} =
        CloudflareEmail.new()
        |> CloudflareEmail.from("sender@example.com")
        |> CloudflareEmail.to("recipient@example.com")
        |> CloudflareEmail.subject("Test")
        |> CloudflareEmail.text_body("Hello!")
        |> CloudflareEmail.deliver()

  """
  @spec deliver(email(), keyword()) :: delivery_result()
  def deliver(email, opts \\ []) do
    with :ok <- Email.validate(email) do
      adapter = opts[:adapter] || config(:adapter)
      config = opts[:config] || config()

      :telemetry.span(
        [:cloudflare_email, :deliver],
        %{email: email, adapter: adapter},
        fn ->
          result = adapter.deliver(email, config)
          {result, %{email: email, adapter: adapter, result: result}}
        end
      )
    end
  end

  @doc """
  Delivers the email, raising an exception on failure.

  ## Examples

      response =
        CloudflareEmail.new()
        |> CloudflareEmail.from("sender@example.com")
        |> CloudflareEmail.to("recipient@example.com")
        |> CloudflareEmail.subject("Test")
        |> CloudflareEmail.text_body("Hello!")
        |> CloudflareEmail.deliver!()

  """
  @spec deliver!(email(), keyword()) :: map()
  def deliver!(email, opts \\ []) do
    case deliver(email, opts) do
      {:ok, response} -> response
      {:error, reason} -> raise CloudflareEmail.DeliveryError, reason: reason
    end
  end

  @doc """
  Returns the current configuration.
  """
  @spec config() :: keyword()
  def config do
    Application.get_all_env(:cloudflare_email)
  end

  @doc """
  Returns a specific configuration value.
  """
  @spec config(atom(), term()) :: term()
  def config(key, default \\ nil) do
    Application.get_env(:cloudflare_email, key, default)
  end
end
