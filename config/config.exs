import Config

# Default configuration for CloudflareEmail
# Override these values in your application's config

# config :cloudflare_email,
#   adapter: CloudflareEmail.Adapters.Local,
#   output_dir: "/tmp/emails"

# Import environment specific config
import_config "#{config_env()}.exs"
