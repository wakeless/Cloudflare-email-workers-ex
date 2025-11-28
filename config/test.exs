import Config

# Test configuration
config :cloudflare_email,
  adapter: CloudflareEmail.Adapters.Local,
  log_level: :warning
