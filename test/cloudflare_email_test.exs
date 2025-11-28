defmodule CloudflareEmailTest do
  use ExUnit.Case, async: true

  alias CloudflareEmail
  alias CloudflareEmail.Email

  describe "new/0" do
    test "creates an empty email" do
      email = CloudflareEmail.new()

      assert %Email{} = email
      assert email.from == nil
      assert email.to == []
      assert email.subject == nil
    end
  end

  describe "from/2" do
    test "sets from address with string" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.from("sender@example.com")

      assert email.from == %{email: "sender@example.com", name: nil}
    end

    test "sets from address with tuple" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.from({"John Doe", "john@example.com"})

      assert email.from == %{email: "john@example.com", name: "John Doe"}
    end
  end

  describe "to/2" do
    test "adds recipient with string" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.to("recipient@example.com")

      assert email.to == [%{email: "recipient@example.com", name: nil}]
    end

    test "adds multiple recipients" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.to("first@example.com")
        |> CloudflareEmail.to({"Jane", "jane@example.com"})

      assert length(email.to) == 2
      assert Enum.at(email.to, 0) == %{email: "first@example.com", name: nil}
      assert Enum.at(email.to, 1) == %{email: "jane@example.com", name: "Jane"}
    end
  end

  describe "cc/2" do
    test "adds CC recipient" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.cc("cc@example.com")

      assert email.cc == [%{email: "cc@example.com", name: nil}]
    end
  end

  describe "bcc/2" do
    test "adds BCC recipient" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.bcc("bcc@example.com")

      assert email.bcc == [%{email: "bcc@example.com", name: nil}]
    end
  end

  describe "reply_to/2" do
    test "sets reply-to address" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.reply_to("replies@example.com")

      assert email.reply_to == %{email: "replies@example.com", name: nil}
    end
  end

  describe "subject/2" do
    test "sets subject" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.subject("Test Subject")

      assert email.subject == "Test Subject"
    end
  end

  describe "text_body/2" do
    test "sets text body" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.text_body("Plain text content")

      assert email.text_body == "Plain text content"
    end
  end

  describe "html_body/2" do
    test "sets HTML body" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.html_body("<h1>Hello</h1>")

      assert email.html_body == "<h1>Hello</h1>"
    end
  end

  describe "attachment/4" do
    test "adds attachment" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.attachment("test.pdf", "pdf content", "application/pdf")

      assert length(email.attachments) == 1
      assert hd(email.attachments).filename == "test.pdf"
      assert hd(email.attachments).content == "pdf content"
      assert hd(email.attachments).content_type == "application/pdf"
    end
  end

  describe "header/3" do
    test "adds custom header" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.header("X-Custom", "value")

      assert email.headers == %{"X-Custom" => "value"}
    end

    test "adds multiple headers" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.header("X-First", "1")
        |> CloudflareEmail.header("X-Second", "2")

      assert email.headers == %{"X-First" => "1", "X-Second" => "2"}
    end
  end

  describe "pipeline usage" do
    test "builds complete email" do
      email =
        CloudflareEmail.new()
        |> CloudflareEmail.from({"Acme Corp", "noreply@acme.com"})
        |> CloudflareEmail.to("customer@example.com")
        |> CloudflareEmail.cc("manager@acme.com")
        |> CloudflareEmail.subject("Order Confirmation")
        |> CloudflareEmail.text_body("Thank you for your order!")
        |> CloudflareEmail.html_body("<h1>Thank you!</h1>")
        |> CloudflareEmail.header("X-Order-ID", "12345")

      assert email.from == %{email: "noreply@acme.com", name: "Acme Corp"}
      assert length(email.to) == 1
      assert length(email.cc) == 1
      assert email.subject == "Order Confirmation"
      assert email.text_body == "Thank you for your order!"
      assert email.html_body == "<h1>Thank you!</h1>"
      assert email.headers == %{"X-Order-ID" => "12345"}
    end
  end
end
