defmodule CloudflareEmail.EmailTest do
  use ExUnit.Case, async: true

  alias CloudflareEmail.Email

  describe "validate/1" do
    test "returns :ok for valid email" do
      email = %Email{
        from: %{email: "sender@example.com", name: nil},
        to: [%{email: "recipient@example.com", name: nil}],
        subject: "Test",
        text_body: "Hello"
      }

      assert :ok = Email.validate(email)
    end

    test "returns error when from is missing" do
      email = %Email{
        to: [%{email: "recipient@example.com", name: nil}],
        subject: "Test",
        text_body: "Hello"
      }

      assert {:error, :missing_from} = Email.validate(email)
    end

    test "returns error when to is empty" do
      email = %Email{
        from: %{email: "sender@example.com", name: nil},
        to: [],
        subject: "Test",
        text_body: "Hello"
      }

      assert {:error, :missing_to} = Email.validate(email)
    end

    test "returns error when subject is missing" do
      email = %Email{
        from: %{email: "sender@example.com", name: nil},
        to: [%{email: "recipient@example.com", name: nil}],
        text_body: "Hello"
      }

      assert {:error, :missing_subject} = Email.validate(email)
    end

    test "returns error when body is missing" do
      email = %Email{
        from: %{email: "sender@example.com", name: nil},
        to: [%{email: "recipient@example.com", name: nil}],
        subject: "Test"
      }

      assert {:error, :missing_body} = Email.validate(email)
    end

    test "accepts email with only html_body" do
      email = %Email{
        from: %{email: "sender@example.com", name: nil},
        to: [%{email: "recipient@example.com", name: nil}],
        subject: "Test",
        html_body: "<p>Hello</p>"
      }

      assert :ok = Email.validate(email)
    end
  end

  describe "normalize_address/1" do
    test "normalizes string address" do
      assert Email.normalize_address("test@example.com") == %{
               email: "test@example.com",
               name: nil
             }
    end

    test "normalizes tuple address" do
      assert Email.normalize_address({"John", "john@example.com"}) == %{
               email: "john@example.com",
               name: "John"
             }
    end

    test "normalizes map address" do
      assert Email.normalize_address(%{email: "test@example.com", name: "Test"}) == %{
               email: "test@example.com",
               name: "Test"
             }
    end
  end

  describe "to_map/1" do
    test "converts email to map" do
      email = %Email{
        from: %{email: "sender@example.com", name: "Sender"},
        to: [%{email: "recipient@example.com", name: nil}],
        subject: "Test Subject",
        text_body: "Hello",
        html_body: "<p>Hello</p>"
      }

      map = Email.to_map(email)

      assert map.from == %{email: "sender@example.com", name: "Sender"}
      assert map.to == [%{email: "recipient@example.com", name: nil}]
      assert map.subject == "Test Subject"
      assert map.text == "Hello"
      assert map.html == "<p>Hello</p>"
    end

    test "excludes empty optional fields" do
      email = %Email{
        from: %{email: "sender@example.com", name: nil},
        to: [%{email: "recipient@example.com", name: nil}],
        subject: "Test",
        text_body: "Hello"
      }

      map = Email.to_map(email)

      refute Map.has_key?(map, :cc)
      refute Map.has_key?(map, :bcc)
      refute Map.has_key?(map, :reply_to)
      refute Map.has_key?(map, :html)
      refute Map.has_key?(map, :attachments)
      refute Map.has_key?(map, :headers)
    end

    test "includes attachments with base64 encoding" do
      email = %Email{
        from: %{email: "sender@example.com", name: nil},
        to: [%{email: "recipient@example.com", name: nil}],
        subject: "Test",
        text_body: "Hello",
        attachments: [
          %{filename: "test.txt", content: "content", content_type: "text/plain"}
        ]
      }

      map = Email.to_map(email)

      assert [attachment] = map.attachments
      assert attachment.filename == "test.txt"
      assert attachment.content == Base.encode64("content")
      assert attachment.content_type == "text/plain"
    end
  end

  describe "new/1" do
    test "creates email with attributes" do
      email =
        Email.new(
          from: %{email: "sender@example.com", name: nil},
          subject: "Test"
        )

      assert email.from == %{email: "sender@example.com", name: nil}
      assert email.subject == "Test"
    end
  end
end
