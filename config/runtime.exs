import Config

# Runtime configuration for production deployments
# These values are read at runtime, not compile time

if config_env() == :prod do
  # WorkerProxy adapter configuration
  if worker_url = System.get_env("CLOUDFLARE_WORKER_URL") do
    config :cloudflare_email,
      adapter: CloudflareEmail.Adapters.WorkerProxy,
      worker_url: worker_url,
      api_token: System.get_env("CLOUDFLARE_API_TOKEN")
  end

  # CloudflareAPI adapter configuration
  if account_id = System.get_env("CLOUDFLARE_ACCOUNT_ID") do
    config :cloudflare_email,
      adapter: CloudflareEmail.Adapters.CloudflareAPI,
      account_id: account_id,
      api_token: System.get_env("CLOUDFLARE_API_TOKEN"),
      zone_id: System.get_env("CLOUDFLARE_ZONE_ID")
  end

  # Default sender address
  if default_from = System.get_env("CLOUDFLARE_EMAIL_FROM") do
    config :cloudflare_email, default_from: default_from
  end
end
