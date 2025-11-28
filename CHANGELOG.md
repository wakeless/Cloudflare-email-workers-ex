# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2024-11-28

### Added

- Initial release
- Core `CloudflareEmail` module with pipeline-friendly API
- `CloudflareEmail.Email` struct for building email messages
- Support for to, from, cc, bcc, reply-to addresses
- HTML and plain text body support
- Attachments support with base64 encoding
- Custom headers support
- Three built-in adapters:
  - `WorkerProxy` - For Cloudflare Worker email proxies
  - `CloudflareAPI` - For official Cloudflare Email Service API
  - `Local` - For development and testing
- `CloudflareEmail.Adapter` behaviour for custom adapters
- `CloudflareEmail.DeliveryError` exception with detailed error messages
- Telemetry integration for observability
- Comprehensive test suite
- Full documentation with examples
