ExUnit.start()

# Set up Mox for adapter mocking
Mox.defmock(CloudflareEmail.MockAdapter, for: CloudflareEmail.Adapter)
