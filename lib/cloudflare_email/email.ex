defmodule CloudflareEmail.Email do
  @moduledoc """
  Struct and functions for building email messages.

  This module provides the core data structure for emails and functions
  to construct them in a pipeline-friendly way.

  ## Address Formats

  Email addresses can be specified in several formats:

  - Simple string: `"user@example.com"`
  - Tuple with name: `{"John Doe", "john@example.com"}`
  - Map: `%{name: "John Doe", email: "john@example.com"}`

  ## Examples

      alias CloudflareEmail.Email

      email = Email.new()
      |> Email.from({"Acme Corp", "noreply@acme.com"})
      |> Email.to("customer@example.com")
      |> Email.subject("Your order confirmation")
      |> Email.html_body("<h1>Thank you for your order!</h1>")
      |> Email.text_body("Thank you for your order!")

  """

  @type address :: String.t() | {String.t(), String.t()} | %{name: String.t(), email: String.t()}

  @type attachment :: %{
          filename: String.t(),
          content: binary(),
          content_type: String.t()
        }

  @type t :: %__MODULE__{
          from: address() | nil,
          to: [address()],
          cc: [address()],
          bcc: [address()],
          reply_to: address() | nil,
          subject: String.t() | nil,
          text_body: String.t() | nil,
          html_body: String.t() | nil,
          attachments: [attachment()],
          headers: %{String.t() => String.t()}
        }

  defstruct from: nil,
            to: [],
            cc: [],
            bcc: [],
            reply_to: nil,
            subject: nil,
            text_body: nil,
            html_body: nil,
            attachments: [],
            headers: %{}

  @doc """
  Creates a new empty email.
  """
  @spec new() :: t()
  def new do
    %__MODULE__{}
  end

  @doc """
  Creates a new email with the given attributes.

  ## Examples

      Email.new(
        from: "sender@example.com",
        to: ["recipient@example.com"],
        subject: "Hello"
      )

  """
  @spec new(keyword() | map()) :: t()
  def new(attrs) when is_list(attrs) or is_map(attrs) do
    struct(__MODULE__, attrs)
  end

  @doc """
  Sets the sender address.
  """
  @spec from(t(), address()) :: t()
  def from(%__MODULE__{} = email, address) do
    %{email | from: normalize_address(address)}
  end

  @doc """
  Adds a recipient.
  """
  @spec to(t(), address() | [address()]) :: t()
  def to(%__MODULE__{} = email, addresses) when is_list(addresses) do
    normalized = Enum.map(addresses, &normalize_address/1)
    %{email | to: email.to ++ normalized}
  end

  def to(%__MODULE__{} = email, address) do
    %{email | to: email.to ++ [normalize_address(address)]}
  end

  @doc """
  Adds a CC recipient.
  """
  @spec cc(t(), address() | [address()]) :: t()
  def cc(%__MODULE__{} = email, addresses) when is_list(addresses) do
    normalized = Enum.map(addresses, &normalize_address/1)
    %{email | cc: email.cc ++ normalized}
  end

  def cc(%__MODULE__{} = email, address) do
    %{email | cc: email.cc ++ [normalize_address(address)]}
  end

  @doc """
  Adds a BCC recipient.
  """
  @spec bcc(t(), address() | [address()]) :: t()
  def bcc(%__MODULE__{} = email, addresses) when is_list(addresses) do
    normalized = Enum.map(addresses, &normalize_address/1)
    %{email | bcc: email.bcc ++ normalized}
  end

  def bcc(%__MODULE__{} = email, address) do
    %{email | bcc: email.bcc ++ [normalize_address(address)]}
  end

  @doc """
  Sets the reply-to address.
  """
  @spec reply_to(t(), address()) :: t()
  def reply_to(%__MODULE__{} = email, address) do
    %{email | reply_to: normalize_address(address)}
  end

  @doc """
  Sets the email subject.
  """
  @spec subject(t(), String.t()) :: t()
  def subject(%__MODULE__{} = email, subject) when is_binary(subject) do
    %{email | subject: subject}
  end

  @doc """
  Sets the plain text body.
  """
  @spec text_body(t(), String.t()) :: t()
  def text_body(%__MODULE__{} = email, body) when is_binary(body) do
    %{email | text_body: body}
  end

  @doc """
  Sets the HTML body.
  """
  @spec html_body(t(), String.t()) :: t()
  def html_body(%__MODULE__{} = email, body) when is_binary(body) do
    %{email | html_body: body}
  end

  @doc """
  Adds an attachment.
  """
  @spec attachment(t(), String.t(), binary(), String.t()) :: t()
  def attachment(%__MODULE__{} = email, filename, content, content_type)
      when is_binary(filename) and is_binary(content) and is_binary(content_type) do
    attachment = %{
      filename: filename,
      content: content,
      content_type: content_type
    }

    %{email | attachments: email.attachments ++ [attachment]}
  end

  @doc """
  Adds a header.
  """
  @spec header(t(), String.t(), String.t()) :: t()
  def header(%__MODULE__{} = email, name, value)
      when is_binary(name) and is_binary(value) do
    %{email | headers: Map.put(email.headers, name, value)}
  end

  @doc """
  Validates the email for required fields.

  Returns `:ok` if valid, or `{:error, reason}` if invalid.
  """
  @spec validate(t()) :: :ok | {:error, term()}
  def validate(%__MODULE__{} = email) do
    cond do
      is_nil(email.from) ->
        {:error, :missing_from}

      email.to == [] ->
        {:error, :missing_to}

      is_nil(email.subject) ->
        {:error, :missing_subject}

      is_nil(email.text_body) and is_nil(email.html_body) ->
        {:error, :missing_body}

      true ->
        :ok
    end
  end

  @doc """
  Converts an address to a normalized map format.
  """
  @spec normalize_address(address()) :: %{email: String.t(), name: String.t() | nil}
  def normalize_address(address) when is_binary(address) do
    %{email: address, name: nil}
  end

  def normalize_address({name, email}) when is_binary(name) and is_binary(email) do
    %{email: email, name: name}
  end

  def normalize_address(%{email: email} = addr) when is_binary(email) do
    %{email: email, name: Map.get(addr, :name)}
  end

  @doc """
  Converts the email to a JSON-serializable map.
  """
  @spec to_map(t()) :: map()
  def to_map(%__MODULE__{} = email) do
    %{
      from: email.from,
      to: email.to,
      subject: email.subject
    }
    |> maybe_put(:cc, email.cc, & &1 != [])
    |> maybe_put(:bcc, email.bcc, & &1 != [])
    |> maybe_put(:reply_to, email.reply_to, &(not is_nil(&1)))
    |> maybe_put(:text, email.text_body, &(not is_nil(&1)))
    |> maybe_put(:html, email.html_body, &(not is_nil(&1)))
    |> maybe_put(:attachments, format_attachments(email.attachments), & &1 != [])
    |> maybe_put(:headers, email.headers, & &1 != %{})
  end

  defp format_attachments(attachments) do
    Enum.map(attachments, fn att ->
      %{
        filename: att.filename,
        content: Base.encode64(att.content),
        content_type: att.content_type
      }
    end)
  end

  defp maybe_put(map, _key, _value, nil), do: map

  defp maybe_put(map, key, value, condition) do
    if condition.(value) do
      Map.put(map, key, value)
    else
      map
    end
  end
end
