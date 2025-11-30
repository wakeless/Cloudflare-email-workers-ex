defmodule CloudflareEmail.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/your-org/cloudflare_email"

  def project do
    [
      app: :cloudflare_email,
      version: @version,
      elixir: "~> 1.14",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: description(),
      package: package(),
      docs: docs(),
      name: "CloudflareEmail",
      source_url: @source_url
    ]
  end

  def application do
    [
      extra_applications: [:logger],
      mod: {CloudflareEmail.Application, []}
    ]
  end

  defp deps do
    [
      {:req, "~> 0.5"},
      {:jason, "~> 1.4"},
      {:nimble_options, "~> 1.0"},
      {:telemetry, "~> 1.0"},
      {:mail, "~> 0.3", optional: true},
      {:ex_doc, "~> 0.31", only: :dev, runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:mox, "~> 1.1", only: :test}
    ]
  end

  defp description do
    """
    Elixir client for Cloudflare Email Workers - send transactional emails
    through Cloudflare's email service with support for multiple adapters.
    """
  end

  defp package do
    [
      licenses: ["MIT"],
      links: %{
        "GitHub" => @source_url,
        "Cloudflare Email Docs" => "https://developers.cloudflare.com/email-routing/email-workers/"
      }
    ]
  end

  defp docs do
    [
      main: "readme",
      extras: ["README.md", "CHANGELOG.md"],
      source_ref: "v#{@version}",
      formatters: ["html"]
    ]
  end
end
