import Config

# Production configuration
# These values should be set via runtime configuration or environment variables
#
# Example with WorkerProxy adapter:
# config :cloudflare_email,
#   adapter: CloudflareEmail.Adapters.WorkerProxy,
#   worker_url: System.get_env("CLOUDFLARE_WORKER_URL"),
#   api_token: System.get_env("CLOUDFLARE_API_TOKEN")
#
# Example with CloudflareAPI adapter:
# config :cloudflare_email,
#   adapter: CloudflareEmail.Adapters.CloudflareAPI,
#   account_id: System.get_env("CLOUDFLARE_ACCOUNT_ID"),
#   api_token: System.get_env("CLOUDFLARE_API_TOKEN")
