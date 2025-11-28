# CloudflareEmail

An Elixir client library for sending transactional emails through [Cloudflare Email Workers](https://developers.cloudflare.com/email-routing/email-workers/).

## Features

- Simple, pipeline-friendly API for building emails
- Multiple adapter support for different Cloudflare email solutions
- Built-in telemetry for observability
- Local development adapter for testing
- Support for HTML and plain text emails
- Attachments and custom headers
- CC/BCC and reply-to support

## Installation

Add `cloudflare_email` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:cloudflare_email, "~> 0.1.0"}
  ]
end
```

## Quick Start

```elixir
# Build and send an email
CloudflareEmail.new()
|> CloudflareEmail.from({"Acme Corp", "noreply@acme.com"})
|> CloudflareEmail.to("customer@example.com")
|> CloudflareEmail.subject("Welcome to Acme!")
|> CloudflareEmail.text_body("Thanks for signing up!")
|> CloudflareEmail.html_body("<h1>Thanks for signing up!</h1>")
|> CloudflareEmail.deliver()
```

## Configuration

### Using Worker Proxy Adapter

If you have a Cloudflare Worker deployed as an email proxy (like [cloudflare-email](https://github.com/Sh4yy/cloudflare-email)):

```elixir
# config/config.exs
config :cloudflare_email,
  adapter: CloudflareEmail.Adapters.WorkerProxy,
  worker_url: "https://your-worker.your-subdomain.workers.dev",
  api_token: "your-secret-token"
```

### Using Cloudflare Email API Adapter

For the official [Cloudflare Email Service](https://blog.cloudflare.com/email-service/) (currently in private beta):

```elixir
# config/config.exs
config :cloudflare_email,
  adapter: CloudflareEmail.Adapters.CloudflareAPI,
  account_id: "your-cloudflare-account-id",
  api_token: "your-cloudflare-api-token"
```

### Using Local Adapter (Development)

For local development and testing:

```elixir
# config/dev.exs
config :cloudflare_email,
  adapter: CloudflareEmail.Adapters.Local,
  output_dir: "/tmp/emails",  # Optional: write emails to files
  log_level: :debug
```

### Runtime Configuration

For production deployments, use environment variables:

```elixir
# config/runtime.exs
import Config

if config_env() == :prod do
  config :cloudflare_email,
    adapter: CloudflareEmail.Adapters.WorkerProxy,
    worker_url: System.get_env("CLOUDFLARE_WORKER_URL"),
    api_token: System.get_env("CLOUDFLARE_API_TOKEN")
end
```

## Usage

### Building Emails

```elixir
alias CloudflareEmail

# Basic email
email = CloudflareEmail.new()
|> CloudflareEmail.from("sender@yourdomain.com")
|> CloudflareEmail.to("recipient@example.com")
|> CloudflareEmail.subject("Hello!")
|> CloudflareEmail.text_body("This is a test email.")

# Email with named sender
email = CloudflareEmail.new()
|> CloudflareEmail.from({"John Doe", "john@yourdomain.com"})
|> CloudflareEmail.to({"Jane Smith", "jane@example.com"})
|> CloudflareEmail.subject("Meeting Tomorrow")
|> CloudflareEmail.text_body("Let's meet at 10 AM.")

# Email with CC, BCC, and reply-to
email = CloudflareEmail.new()
|> CloudflareEmail.from("noreply@yourdomain.com")
|> CloudflareEmail.to("main@example.com")
|> CloudflareEmail.cc("manager@example.com")
|> CloudflareEmail.bcc("archive@yourdomain.com")
|> CloudflareEmail.reply_to("support@yourdomain.com")
|> CloudflareEmail.subject("Status Update")
|> CloudflareEmail.text_body("Here's your update...")

# Email with HTML body
email = CloudflareEmail.new()
|> CloudflareEmail.from("newsletter@yourdomain.com")
|> CloudflareEmail.to("subscriber@example.com")
|> CloudflareEmail.subject("Weekly Newsletter")
|> CloudflareEmail.text_body("View this email in HTML for best experience.")
|> CloudflareEmail.html_body("""
<html>
  <body>
    <h1>Weekly Newsletter</h1>
    <p>Here are this week's highlights...</p>
  </body>
</html>
""")

# Email with attachments
pdf_content = File.read!("invoice.pdf")

email = CloudflareEmail.new()
|> CloudflareEmail.from("billing@yourdomain.com")
|> CloudflareEmail.to("customer@example.com")
|> CloudflareEmail.subject("Your Invoice")
|> CloudflareEmail.text_body("Please find your invoice attached.")
|> CloudflareEmail.attachment("invoice.pdf", pdf_content, "application/pdf")

# Email with custom headers
email = CloudflareEmail.new()
|> CloudflareEmail.from("notifications@yourdomain.com")
|> CloudflareEmail.to("user@example.com")
|> CloudflareEmail.subject("Notification")
|> CloudflareEmail.text_body("You have a new notification.")
|> CloudflareEmail.header("X-Priority", "1")
|> CloudflareEmail.header("X-Custom-ID", "notification-12345")
```

### Sending Emails

```elixir
# Send with default adapter
case CloudflareEmail.deliver(email) do
  {:ok, response} ->
    IO.puts("Email sent! ID: #{response[:id]}")

  {:error, reason} ->
    IO.puts("Failed to send: #{inspect(reason)}")
end

# Send and raise on error
response = CloudflareEmail.deliver!(email)

# Override adapter for specific delivery
CloudflareEmail.deliver(email, adapter: CloudflareEmail.Adapters.Local)

# Override config for specific delivery
CloudflareEmail.deliver(email, config: [
  worker_url: "https://other-worker.workers.dev",
  api_token: "different-token"
])
```

### Error Handling

```elixir
try do
  CloudflareEmail.deliver!(email)
rescue
  e in CloudflareEmail.DeliveryError ->
    Logger.error("Email delivery failed: #{e.message}")
    Logger.error("Reason: #{inspect(e.reason)}")
end
```

## Adapters

### WorkerProxy

Sends emails through a deployed Cloudflare Worker email proxy.

**Configuration:**
- `worker_url` - URL of your Cloudflare Worker (required)
- `api_token` - Authentication token (required)
- `api_path` - API endpoint path (default: `/api/email`)
- `timeout` - Request timeout in ms (default: 30000)

### CloudflareAPI

Uses the official Cloudflare Email Service REST API.

**Configuration:**
- `account_id` - Cloudflare account ID (required)
- `api_token` - Cloudflare API token (required)
- `zone_id` - Zone ID for domain-specific sending (optional)
- `base_url` - API base URL (default: `https://api.cloudflare.com/client/v4`)
- `timeout` - Request timeout in ms (default: 30000)

### Local

For development and testing. Logs emails and optionally writes them to files.

**Configuration:**
- `output_dir` - Directory to write .eml files (optional)
- `log_level` - Logger level (default: `:info`)
- `callback` - Custom callback function `(email) -> :ok` (optional)

## Creating a Custom Adapter

Implement the `CloudflareEmail.Adapter` behaviour:

```elixir
defmodule MyApp.CustomAdapter do
  @behaviour CloudflareEmail.Adapter

  @impl true
  def deliver(email, config) do
    # Your delivery logic here
    {:ok, %{id: "message-id", status: "sent"}}
  end

  @impl true
  def validate_config(config) do
    # Validate your config
    :ok
  end
end
```

## Telemetry Events

CloudflareEmail emits the following telemetry events:

- `[:cloudflare_email, :deliver, :start]` - Before delivery attempt
- `[:cloudflare_email, :deliver, :stop]` - After successful delivery
- `[:cloudflare_email, :deliver, :exception]` - On delivery exception
- `[:cloudflare_email, :adapter, :*, :request, :start|:stop|:exception]` - Adapter-specific events

Example handler:

```elixir
:telemetry.attach(
  "log-email-delivery",
  [:cloudflare_email, :deliver, :stop],
  fn _event, measurements, metadata, _config ->
    Logger.info("Email delivered in #{measurements.duration}ns")
  end,
  nil
)
```

## Setting Up Cloudflare Email Workers

### Option 1: Deploy a Worker Proxy

1. Clone a worker template like [cloudflare-email](https://github.com/Sh4yy/cloudflare-email)
2. Configure `wrangler.toml` with your email settings
3. Deploy with `wrangler deploy`
4. Set up environment secret: `wrangler secret put TOKEN`

### Option 2: Use Cloudflare Email Service (Beta)

1. Sign up for the [Cloudflare Email Service](https://blog.cloudflare.com/email-service/) private beta
2. Configure your domain in the Cloudflare dashboard
3. Generate an API token with Email sending permissions
4. Use the `CloudflareAPI` adapter

## Requirements

- Elixir 1.14+
- A Cloudflare account with Email Routing enabled
- Verified email addresses in Email Routing

## License

MIT License - see [LICENSE](LICENSE) for details.

## Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Resources

- [Cloudflare Email Workers Documentation](https://developers.cloudflare.com/email-routing/email-workers/)
- [Send Emails from Workers](https://developers.cloudflare.com/email-routing/email-workers/send-email-workers/)
- [Cloudflare Email Service Announcement](https://blog.cloudflare.com/email-service/)
