# AiUtils Ruby SDK

> **Build v1.0.0** — download `aiutils-1.0.0.gem` from the [GitHub Release](https://github.com/Elidia-Technology/aiutils-sdk-ruby/releases/tag/v1.0.0). Registry publishing (RubyGems) is planned for a later stage.


Ruby client for the [AiUtils Developer API](https://developer.aiutils.io). Uses [Faraday](https://lostisland.github.io/faraday/) for HTTP.

## Install

```ruby
gem 'aiutils'
```

Then `bundle install`. Requires Ruby 3.0+.

## Quick Start

```ruby
require 'aiutils'

client = AiUtils::Client.new('ak-dev-YOUR_KEY')

response = client.chat.create(
  model: 'gpt-4o',
  messages: [{ role: 'user', content: 'Hello!' }]
)

puts response['choices'][0]['message']['content']
```

## Configuration

```ruby
client = AiUtils::Client.new('ak-dev-YOUR_KEY',
  base_url: 'https://custom-gateway.example.com',
  timeout: 120,
  max_retries: 3
)
```

## Namespaces

| Namespace       | Methods |
|-----------------|---------|
| `chat`          | `create`, `stream` |
| `images`        | `generate` |
| `embeddings`    | `create` |
| `generations`   | `create`, `get`, `stream` |
| `models`        | `list`, `get`, `pricing` |
| `wallet`        | `balance`, `transactions`, `set_alert_threshold`, `estimate_cost` |
| `billing`       | `list_packs`, `checkout`, `get_invoice` |
| `webhooks`      | `get_config`, `set_config`, `delete_config`, `list_deliveries` |
| `files`         | `upload`, `list` |
| `tools`         | `genres`, `execute` |
| `batch`         | `create`, `status` |
| `teams`         | `create`, `list`, `get`, `add_member`, `remove_member`, `assign_key`, `list_keys` |
| `usage`         | `requests`, `by_key`, `analytics_daily`, `analytics_by_model`, `analytics_by_provider`, `analytics_top_endpoints` |
| `referrals`     | `status`, `enroll`, `claim` |

## Streaming

### Chat

```ruby
client.chat.stream(
  model: 'gpt-4o',
  messages: [{ role: 'user', content: 'Tell me a story' }]
) do |chunk|
  print chunk.dig('choices', 0, 'delta', 'content')
end
```

### Generations

```ruby
client.generations.stream('gen-abc123') do |event|
  puts "Status: #{event['status']}"
end
```

## Error Handling

All API errors are typed:

```ruby
begin
  response = client.chat.create(params)
rescue AiUtils::AuthenticationError       # 401 — invalid or expired API key
rescue AiUtils::InsufficientDTError       # 402 — not enough DT balance
rescue AiUtils::ForbiddenError            # 403 — missing required scope
rescue AiUtils::RateLimitError => e       # 429 — rate limited; e.retry_after has the wait
rescue AiUtils::ProviderError             # 502/503 — upstream provider issue
rescue AiUtils::APIError => e             # other 4xx/5xx; e.status_code, e.message
end
```

Auto-retry on 429 and 5xx with exponential backoff is built in (default 2 retries). Respects the `Retry-After` header.

## Auto-Pagination

Wallet transactions and webhook deliveries support auto-pagination:

```ruby
all_txns = client.wallet.transactions(auto_paginate: true)
# all_txns['transactions'] contains ALL pages accumulated
```

## License

MIT
