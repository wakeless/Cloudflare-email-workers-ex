import Config

# Development configuration
config :cloudflare_email,
  adapter: CloudflareEmail.Adapters.Local,
  output_dir: "/tmp/cloudflare_emails",
  log_level: :debug
