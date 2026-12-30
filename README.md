# AiUtils Ruby SDK

Ruby client for the [AiUtils Developer API](https://developer.aiutils.io). Uses [Faraday](https://lostisland.github.io/faraday/) for HTTP.

## Install

> The gem is not published to RubyGems yet — install from the GitHub source.

```ruby
gem 'aiutils', git: 'https://github.com/Elidia-Technology/aiutils-sdk-ruby'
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
| `quantum`       | `backends`, `submit_circuit`, `get_circuit`, `anneal` |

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

## Quantum

Run quantum circuits and QUBO annealing on the DC API quantum surface.

```ruby
# List backends with real availability + billing model
backends = client.quantum.backends
backends['backends'].each do |b|
  puts "#{b['name']}: available=#{b['is_available']}, billing=#{b['cost_model']['billing']}"
end

# Submit a circuit on a backend (default "local")
job = client.quantum.submit_circuit(
  gates: [{ 'type' => 'h', 'targets' => [0] }, { 'type' => 'cx', 'targets' => [0, 1] }],
  num_qubits: 2,
  shots: 1024
)
puts job['job_id'] # "job_abc123"

# Fetch the result (status, counts, dt_consumed)
result = client.quantum.get_circuit(job['job_id'])
puts result['status'] # "completed"
p result['result']    # counts keyed by bitstring

# Solve a QUBO on the local QAOA engine
solution = client.quantum.anneal(
  qubo: [[-1, 2], [2, -1]],
  p: 1,
  top_k: 1
)
```

Gate shape is `{ "type": "<gate>", "targets": [<qubit>, ...] }`. Allowed types: `h`, `x`, `rx`,
`ry`, `rz`, `cx`, `zz` — `rx`/`ry`/`rz`/`zz` also carry an `angle`; `cx`/`zz` take two targets
`[control, target]`. Qubit 0 is the rightmost bit of a counts key.

### Endpoints

| Method | Path | Description |
|--------|------|-------------|
| GET | `/v1/quantum/backends` | List backends with availability + billing model |
| POST | `/v1/quantum/circuits` | Submit a circuit |
| GET | `/v1/quantum/circuits/{job_id}` | Fetch a circuit job (status, counts, `dt_consumed`) |
| POST | `/v1/quantum/anneal` | Solve a QUBO on the local QAOA engine |

`local` is free; `pennylane` and `braket` are paid per shot. `braket` is unavailable until AWS
credentials are configured. A malformed gate returns HTTP 422; an unavailable backend returns 503.

## License

MIT
