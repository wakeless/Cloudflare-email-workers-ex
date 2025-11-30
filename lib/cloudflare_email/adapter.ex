defmodule CloudflareEmail.Adapter do
  @moduledoc """
  Behaviour for email delivery adapters.

  Adapters implement the actual delivery mechanism for sending emails
  through different Cloudflare email services.

  ## Implementing an Adapter

      defmodule MyApp.CustomAdapter do
        @behaviour CloudflareEmail.Adapter

        @impl true
        def deliver(email, config) do
          # Your delivery logic here
          {:ok, %{id: "message-id"}}
        end
      end

  ## Built-in Adapters

  - `CloudflareEmail.Adapters.WorkerProxy` - For Cloudflare Worker email proxies
  - `CloudflareEmail.Adapters.CloudflareAPI` - For the official Cloudflare Email Service
  - `CloudflareEmail.Adapters.Local` - For local development (writes to file/console)

  """

  alias CloudflareEmail.Email

  @doc """
  Delivers an email using this adapter.

  Returns `{:ok, response}` on success or `{:error, reason}` on failure.
  """
  @callback deliver(email :: Email.t(), config :: keyword()) ::
              {:ok, map()} | {:error, term()}

  @doc """
  Validates the adapter configuration.

  Returns `:ok` if valid, or `{:error, reason}` if invalid.
  """
  @callback validate_config(config :: keyword()) :: :ok | {:error, term()}

  @optional_callbacks [validate_config: 1]
end
