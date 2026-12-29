# frozen_string_literal: true

require "spec_helper"
require "tempfile"
require "json"

RSpec.describe AiUtils do
  let(:api_key) { "ak-test-abc123def456" }
  let(:base_url) { AiUtils::Internal::HttpTransport::DEFAULT_BASE_URL }
  let(:client) { AiUtils::Client.new(api_key, max_retries: 0) }

  def json_headers
    { "Content-Type" => "application/json" }
  end

  def body_of(request)
    JSON.parse(request.body)
  end

  # ---------------------------------------------------------------------
  # Client
  # ---------------------------------------------------------------------
  describe AiUtils::Client do
    it "uses the default base_url when none is given" do
      c = AiUtils::Client.new(api_key)
      expect(c.base_url).to eq("https://developer-api.aiutils.io")
    end

    it "accepts a custom base_url via keyword argument" do
      c = AiUtils::Client.new(api_key, base_url: "https://custom-gateway.example.com")
      expect(c.base_url).to eq("https://custom-gateway.example.com")
    end

    it "chomps a trailing slash from a custom base_url" do
      c = AiUtils::Client.new(api_key, base_url: "https://custom-gateway.example.com/")
      expect(c.base_url).to eq("https://custom-gateway.example.com")
    end

    it "accepts configuration via the block form" do
      c = AiUtils::Client.new(api_key) do |cfg|
        cfg.base_url = "https://block-configured.example.com"
        cfg.timeout = 120
        cfg.max_retries = 5
      end
      expect(c.base_url).to eq("https://block-configured.example.com")
      expect(c.timeout).to eq(120)
      expect(c.max_retries).to eq(5)
    end

    it "uses the default timeout when none is given" do
      c = AiUtils::Client.new(api_key)
      expect(c.timeout).to eq(60)
    end

    it "accepts a custom timeout" do
      c = AiUtils::Client.new(api_key, timeout: 15)
      expect(c.timeout).to eq(15)
    end

    it "uses the default max_retries when none is given" do
      c = AiUtils::Client.new(api_key)
      expect(c.max_retries).to eq(2)
    end

    it "accepts a custom max_retries" do
      c = AiUtils::Client.new(api_key, max_retries: 7)
      expect(c.max_retries).to eq(7)
    end

    it "allows updating base_url after construction" do
      client.base_url = "https://updated.example.com"
      expect(client.base_url).to eq("https://updated.example.com")
    end

    it "allows updating timeout after construction" do
      client.timeout = 42
      expect(client.timeout).to eq(42)
    end

    it "allows updating max_retries after construction" do
      client.max_retries = 9
      expect(client.max_retries).to eq(9)
    end

    it "exposes the underlying transport" do
      expect(client.transport).to be_a(AiUtils::Internal::HttpTransport)
    end

    it "exposes all 17 namespaces as non-nil" do
      namespaces = %i[chat images embeddings generations models wallet billing
                       webhooks files tools batch teams usage referrals
                       account vault rag]
      namespaces.each do |ns|
        expect(client.public_send(ns)).not_to be_nil
      end
    end

    it "exposes #chat as a ChatCompletions instance" do
      expect(client.chat).to be_a(AiUtils::Resources::ChatCompletions)
    end

    it "exposes #images as an Images instance" do
      expect(client.images).to be_a(AiUtils::Resources::Images)
    end

    it "exposes #embeddings as an Embeddings instance" do
      expect(client.embeddings).to be_a(AiUtils::Resources::Embeddings)
    end

    it "exposes #generations as a Generations instance" do
      expect(client.generations).to be_a(AiUtils::Resources::Generations)
    end

    it "exposes #models as a Models instance" do
      expect(client.models).to be_a(AiUtils::Resources::Models)
    end

    it "exposes #wallet as a Wallet instance" do
      expect(client.wallet).to be_a(AiUtils::Resources::Wallet)
    end

    it "exposes #billing as a Billing instance" do
      expect(client.billing).to be_a(AiUtils::Resources::Billing)
    end

    it "exposes #webhooks as a Webhooks instance" do
      expect(client.webhooks).to be_a(AiUtils::Resources::Webhooks)
    end

    it "exposes #files as a Files instance" do
      expect(client.files).to be_a(AiUtils::Resources::Files)
    end

    it "exposes #tools as a Tools instance" do
      expect(client.tools).to be_a(AiUtils::Resources::Tools)
    end

    it "exposes #batch as a Batch instance" do
      expect(client.batch).to be_a(AiUtils::Resources::Batch)
    end

    it "exposes #teams as a Teams instance" do
      expect(client.teams).to be_a(AiUtils::Resources::Teams)
    end

    it "exposes #usage as a Usage instance" do
      expect(client.usage).to be_a(AiUtils::Resources::Usage)
    end

    it "exposes #referrals as a Referrals instance" do
      expect(client.referrals).to be_a(AiUtils::Resources::Referrals)
    end

    it "exposes #account as an Account instance" do
      expect(client.account).to be_a(AiUtils::Resources::Account)
    end

    it "exposes #vault as a Vault instance" do
      expect(client.vault).to be_a(AiUtils::Resources::Vault)
    end

    it "exposes #rag as a Rag instance" do
      expect(client.rag).to be_a(AiUtils::Resources::Rag)
    end
  end

  # ---------------------------------------------------------------------
  # Errors
  # ---------------------------------------------------------------------
  describe "error classification" do
    it "raises AuthenticationError on 401" do
      stub_request(:get, "#{base_url}/v1/wallet/balance")
        .to_return(status: 401, body: { error: { message: "Invalid API key" } }.to_json, headers: json_headers)

      expect { client.wallet.balance }.to raise_error(AiUtils::Errors::AuthenticationError) do |e|
        expect(e.status_code).to eq(401)
        expect(e.message).to eq("Invalid API key")
        expect(e.to_s).to eq("aiutils: Invalid API key (HTTP 401)")
      end
    end

    it "raises InsufficientDtError on 402" do
      stub_request(:get, "#{base_url}/v1/wallet/balance")
        .to_return(status: 402, body: { error: { message: "Not enough DT" } }.to_json, headers: json_headers)

      expect { client.wallet.balance }.to raise_error(AiUtils::Errors::InsufficientDtError) do |e|
        expect(e.status_code).to eq(402)
        expect(e.message).to eq("Not enough DT")
      end
    end

    it "raises ForbiddenError on 403" do
      stub_request(:get, "#{base_url}/v1/wallet/balance")
        .to_return(status: 403, body: { error: { message: "Scope not allowed" } }.to_json, headers: json_headers)

      expect { client.wallet.balance }.to raise_error(AiUtils::Errors::ForbiddenError) do |e|
        expect(e.status_code).to eq(403)
        expect(e.message).to eq("Scope not allowed")
      end
    end

    it "raises RateLimitError on 429 and captures retry_after" do
      stub_request(:get, "#{base_url}/v1/wallet/balance")
        .to_return(
          status: 429,
          body: { error: { message: "Too many requests" } }.to_json,
          headers: json_headers.merge("Retry-After" => "5")
        )

      expect { client.wallet.balance }.to raise_error(AiUtils::Errors::RateLimitError) do |e|
        expect(e.status_code).to eq(429)
        expect(e.retry_after).to eq("5")
      end
    end

    it "raises ProviderError on 502" do
      stub_request(:get, "#{base_url}/v1/wallet/balance")
        .to_return(status: 502, body: { error: { message: "Upstream provider failed" } }.to_json, headers: json_headers)

      expect { client.wallet.balance }.to raise_error(AiUtils::Errors::ProviderError) do |e|
        expect(e.status_code).to eq(502)
      end
    end

    it "raises ApiError on 422 and falls back to the detail field" do
      stub_request(:get, "#{base_url}/v1/wallet/balance")
        .to_return(status: 422, body: { detail: "Validation failed" }.to_json, headers: json_headers)

      expect { client.wallet.balance }.to raise_error(AiUtils::Errors::ApiError) do |e|
        expect(e.status_code).to eq(422)
        expect(e.message).to eq("Validation failed")
      end
    end

    it "every specific error is a kind of AiUtilsError" do
      expect(AiUtils::Errors::AuthenticationError.ancestors).to include(AiUtils::Errors::AiUtilsError)
      expect(AiUtils::Errors::InsufficientDtError.ancestors).to include(AiUtils::Errors::AiUtilsError)
      expect(AiUtils::Errors::ForbiddenError.ancestors).to include(AiUtils::Errors::AiUtilsError)
      expect(AiUtils::Errors::RateLimitError.ancestors).to include(AiUtils::Errors::AiUtilsError)
      expect(AiUtils::Errors::ProviderError.ancestors).to include(AiUtils::Errors::AiUtilsError)
      expect(AiUtils::Errors::ApiError.ancestors).to include(AiUtils::Errors::AiUtilsError)
      expect(AiUtils::Errors::AiUtilsError.ancestors).to include(StandardError)
    end

    it "formats to_s without a status code" do
      error = AiUtils::Errors::ApiError.new("something went wrong")
      expect(error.to_s).to eq("aiutils: something went wrong")
      expect(error.status_code).to be_nil
    end
  end

  # ---------------------------------------------------------------------
  # Chat completions
  # ---------------------------------------------------------------------
  describe "ChatCompletions" do
    it "#create sends the request and returns the parsed response" do
      request = { model: "gpt-4o", messages: [{ role: "user", content: "Hi" }] }
      response_body = {
        "id" => "chatcmpl-1",
        "choices" => [{ "message" => { "role" => "assistant", "content" => "Hello!" } }]
      }

      stub_request(:post, "#{base_url}/v1/chat/completions")
        .with { |req| body_of(req) == { "model" => "gpt-4o", "messages" => [{ "role" => "user", "content" => "Hi" }] } }
        .to_return(status: 200, body: response_body.to_json, headers: json_headers)

      result = client.chat.create(request)
      expect(result["id"]).to eq("chatcmpl-1")
      expect(result.dig("choices", 0, "message", "content")).to eq("Hello!")
    end

    it "#create propagates AuthenticationError on 401" do
      stub_request(:post, "#{base_url}/v1/chat/completions")
        .to_return(status: 401, body: { error: { message: "bad key" } }.to_json, headers: json_headers)

      expect { client.chat.create(model: "gpt-4o", messages: []) }
        .to raise_error(AiUtils::Errors::AuthenticationError)
    end

    it "#stream sets stream:true and yields decoded SSE chunks" do
      raw_sse = "data: {\"choices\":[{\"delta\":{\"content\":\"Hel\"}}]}\n\n" \
                "data: {\"choices\":[{\"delta\":{\"content\":\"lo\"}}]}\n\n" \
                "data: [DONE]\n\n"

      stub_request(:post, "#{base_url}/v1/chat/completions/stream")
        .with { |req| body_of(req)["stream"] == true }
        .to_return(status: 200, body: raw_sse, headers: { "Content-Type" => "text/event-stream" })

      chunks = client.chat.stream(model: "gpt-4o", messages: [{ role: "user", content: "Hi" }]).to_a
      expect(chunks.length).to eq(2)
      expect(chunks[0].dig("choices", 0, "delta", "content")).to eq("Hel")
      expect(chunks[1].dig("choices", 0, "delta", "content")).to eq("lo")
    end

    it "#create forwards response_format (OpenAI JSON mode) in the body" do
      stub_request(:post, "#{base_url}/v1/chat/completions")
        .with { |req| body_of(req)["response_format"] == { "type" => "json_object" } }
        .to_return(status: 200, body: { "id" => "chatcmpl-1", "choices" => [] }.to_json, headers: json_headers)

      result = client.chat.create(
        { model: "gpt-4o", messages: [{ role: "user", content: "Hi" }] },
        response_format: { type: "json_object" }
      )
      expect(result["id"]).to eq("chatcmpl-1")
    end

    it "#create omits response_format when not provided" do
      stub_request(:post, "#{base_url}/v1/chat/completions")
        .with { |req| !body_of(req).key?("response_format") }
        .to_return(status: 200, body: { "id" => "chatcmpl-1", "choices" => [] }.to_json, headers: json_headers)

      client.chat.create(model: "gpt-4o", messages: [])
    end

    it "#create rejects a truthy stream flag (keyword form) and never sends a request" do
      expect { client.chat.create(model: "gpt-4o", messages: [], stream: true) }
        .to raise_error(ArgumentError, /#stream/)
      expect(a_request(:post, "#{base_url}/v1/chat/completions")).not_to have_been_made
    end

    it "#create rejects a truthy stream flag (Hash form) and never sends a request" do
      expect { client.chat.create({ model: "gpt-4o", messages: [], stream: true }) }
        .to raise_error(ArgumentError)
      expect(a_request(:post, "#{base_url}/v1/chat/completions")).not_to have_been_made
    end

    it "#create proceeds when stream is absent or false" do
      response_body = { "id" => "chatcmpl-1", "choices" => [] }
      stub_request(:post, "#{base_url}/v1/chat/completions")
        .to_return(status: 200, body: response_body.to_json, headers: json_headers)

      result = client.chat.create(model: "gpt-4o", messages: [])
      expect(result["id"]).to eq("chatcmpl-1")

      result = client.chat.create({ model: "gpt-4o", messages: [], stream: false })
      expect(result["id"]).to eq("chatcmpl-1")

      expect(a_request(:post, "#{base_url}/v1/chat/completions")).to have_been_made.twice
    end

    it "#stream forwards response_format and keeps stream:true" do
      raw_sse = "data: {\"choices\":[{\"delta\":{\"content\":\"Hel\"}}]}\n\ndata: [DONE]\n\n"
      stub_request(:post, "#{base_url}/v1/chat/completions/stream")
        .with { |req| body_of(req)["stream"] == true && body_of(req)["response_format"] == { "type" => "json_object" } }
        .to_return(status: 200, body: raw_sse, headers: { "Content-Type" => "text/event-stream" })

      chunks = client.chat.stream(
        { model: "gpt-4o", messages: [] },
        response_format: { type: "json_object" }
      ).to_a
      expect(chunks.length).to eq(1)
    end
  end

  # ---------------------------------------------------------------------
  # Images
  # ---------------------------------------------------------------------
  describe "Images" do
    it "#generate returns the parsed image response" do
      stub_request(:post, "#{base_url}/v1/images/generations")
        .to_return(status: 200, body: { "data" => [{ "url" => "https://img.example.com/1.png" }] }.to_json,
                   headers: json_headers)

      result = client.images.generate(model: "flux-pro", prompt: "a red fox", n: 1)
      expect(result.dig("data", 0, "url")).to eq("https://img.example.com/1.png")
    end

    it "#generate forwards multi-image requests" do
      stub_request(:post, "#{base_url}/v1/images/generations")
        .with { |req| body_of(req)["n"] == 3 }
        .to_return(status: 200, body: { "data" => Array.new(3) { |i| { "url" => "https://img.example.com/#{i}.png" } } }.to_json,
                   headers: json_headers)

      result = client.images.generate(model: "flux-pro", prompt: "cats", n: 3)
      expect(result["data"].length).to eq(3)
    end
  end

  # ---------------------------------------------------------------------
  # Embeddings
  # ---------------------------------------------------------------------
  describe "Embeddings" do
    it "#create returns the parsed embedding response" do
      stub_request(:post, "#{base_url}/v1/embeddings")
        .to_return(status: 200, body: { "data" => [{ "embedding" => [0.1, 0.2, 0.3] }] }.to_json, headers: json_headers)

      result = client.embeddings.create(model: "text-embed-3", input: "hello world")
      expect(result.dig("data", 0, "embedding")).to eq([0.1, 0.2, 0.3])
    end

    it "#create supports batched array input" do
      stub_request(:post, "#{base_url}/v1/embeddings")
        .with { |req| body_of(req)["input"] == %w[a b] }
        .to_return(status: 200, body: { "data" => [{ "embedding" => [0.1] }, { "embedding" => [0.2] }] }.to_json,
                   headers: json_headers)

      result = client.embeddings.create(model: "text-embed-3", input: %w[a b])
      expect(result["data"].length).to eq(2)
    end
  end

  # ---------------------------------------------------------------------
  # Generations
  # ---------------------------------------------------------------------
  describe "Generations" do
    it "#create defaults the timeout to 300 seconds when not given" do
      stub_request(:post, "#{base_url}/v1/generations")
        .with { |req| body_of(req)["timeout"] == 300 }
        .to_return(status: 200, body: { "id" => "gen_1", "status" => "completed" }.to_json, headers: json_headers)

      result = client.generations.create(model: "video-gen", parameters: {})
      expect(result["status"]).to eq("completed")
    end

    it "#create returns immediately when not waiting for completion" do
      stub_request(:post, "#{base_url}/v1/generations")
        .to_return(status: 200, body: { "id" => "gen_2", "status" => "processing" }.to_json, headers: json_headers)

      result = client.generations.create(model: "video-gen", parameters: {})
      expect(result["status"]).to eq("processing")
    end

    it "#create polls #get until completion when wait_for_completion is set" do
      stub_request(:post, "#{base_url}/v1/generations")
        .to_return(status: 200, body: { "id" => "gen_3", "status" => "processing" }.to_json, headers: json_headers)
      stub_request(:get, "#{base_url}/v1/generations/gen_3")
        .to_return(status: 200, body: { "id" => "gen_3", "status" => "completed", "result" => "done" }.to_json,
                   headers: json_headers)

      allow(client.generations).to receive(:sleep)

      result = client.generations.create(model: "video-gen", parameters: {}, wait_for_completion: true, timeout: 30)
      expect(result["status"]).to eq("completed")
      expect(result["result"]).to eq("done")
      expect(client.generations).to have_received(:sleep).at_least(:once)
    end

    it "#get fetches a generation by id" do
      stub_request(:get, "#{base_url}/v1/generations/gen_42")
        .to_return(status: 200, body: { "id" => "gen_42", "status" => "completed" }.to_json, headers: json_headers)

      result = client.generations.get("gen_42")
      expect(result["id"]).to eq("gen_42")
    end

    it "#stream yields decoded progress events" do
      raw_sse = "data: {\"progress\":25}\n\ndata: {\"progress\":100}\n\ndata: [DONE]\n\n"

      stub_request(:get, "#{base_url}/v1/generations/gen_9/stream")
        .to_return(status: 200, body: raw_sse, headers: { "Content-Type" => "text/event-stream" })

      events = client.generations.stream("gen_9").to_a
      expect(events.map { |e| e["progress"] }).to eq([25, 100])
    end
  end

  # ---------------------------------------------------------------------
  # Models
  # ---------------------------------------------------------------------
  describe "Models" do
    it "#list applies only the given filters as query params" do
      stub_request(:get, "#{base_url}/v1/models")
        .with(query: { "category" => "chat", "vendor" => "openai" })
        .to_return(status: 200, body: { "data" => [{ "id" => "gpt-4o" }] }.to_json, headers: json_headers)

      result = client.models.list(category: "chat", vendor: "openai")
      expect(result.dig("data", 0, "id")).to eq("gpt-4o")
    end

    it "#get fetches a single model by id" do
      stub_request(:get, "#{base_url}/v1/models/gpt-4o")
        .to_return(status: 200, body: { "id" => "gpt-4o", "context_window" => 128_000 }.to_json, headers: json_headers)

      result = client.models.get("gpt-4o")
      expect(result["context_window"]).to eq(128_000)
    end

    it "#pricing estimates the cost for a model and parameters" do
      stub_request(:post, "#{base_url}/v1/pricing/estimate")
        .with { |req| body_of(req) == { "model" => "gpt-4o", "parameters" => { "tokens" => 1000 } } }
        .to_return(status: 200, body: { "estimated_dt" => 1.5 }.to_json, headers: json_headers)

      result = client.models.pricing("gpt-4o", tokens: 1000)
      expect(result["estimated_dt"]).to eq(1.5)
    end

    it "#get_pricing returns the catalog price card for a model" do
      stub_request(:get, "#{base_url}/v1/models/gpt-4o/pricing")
        .to_return(status: 200, body: {
          "model_id" => "gpt-4o",
          "pricing" => { "credits" => 2.5, "unit" => "1M tokens", "free" => false },
          "usd_to_dt" => 300
        }.to_json, headers: json_headers)

      result = client.models.get_pricing("gpt-4o")
      expect(result["model_id"]).to eq("gpt-4o")
      expect(result["pricing"]["credits"]).to eq(2.5)
      expect(result["usd_to_dt"]).to eq(300)
    end
  end

  # ---------------------------------------------------------------------
  # Wallet
  # ---------------------------------------------------------------------
  describe "Wallet" do
    it "#balance returns the parsed wallet balance" do
      stub_request(:get, "#{base_url}/v1/wallet/balance")
        .to_return(status: 200, body: { "balance_dt" => 42.5 }.to_json, headers: json_headers)

      result = client.wallet.balance
      expect(result["balance_dt"]).to eq(42.5)
    end

    it "#transactions returns a single page" do
      stub_request(:get, "#{base_url}/v1/wallet/transactions")
        .with(query: { "limit" => "10" })
        .to_return(status: 200, body: { "transactions" => [{ "id" => "tx_1" }], "has_more" => false }.to_json,
                   headers: json_headers)

      result = client.wallet.transactions(limit: 10)
      expect(result["transactions"].length).to eq(1)
      expect(result["has_more"]).to eq(false)
    end

    it "#transactions_auto_paginate walks every page using the created_at cursor" do
      stub_request(:get, "#{base_url}/v1/wallet/transactions")
        .with(query: {})
        .to_return(status: 200, body: {
          "transactions" => [{ "id" => "tx_1", "created_at" => "t1" }, { "id" => "tx_2", "created_at" => "t2" }],
          "has_more" => true
        }.to_json, headers: json_headers)

      stub_request(:get, "#{base_url}/v1/wallet/transactions")
        .with(query: { "after" => "t2" })
        .to_return(status: 200, body: {
          "transactions" => [{ "id" => "tx_3", "created_at" => "t3" }],
          "has_more" => false
        }.to_json, headers: json_headers)

      result = client.wallet.transactions_auto_paginate
      expect(result["transactions"].map { |t| t["id"] }).to eq(%w[tx_1 tx_2 tx_3])
      expect(result["has_more"]).to eq(false)
    end

    it "#set_alert_threshold posts the threshold in DT" do
      stub_request(:post, "#{base_url}/v1/wallet/alert-threshold")
        .with { |req| body_of(req) == { "threshold_dt" => 25 } }
        .to_return(status: 200, body: { "threshold_dt" => 25 }.to_json, headers: json_headers)

      result = client.wallet.set_alert_threshold(25)
      expect(result["threshold_dt"]).to eq(25)
    end

    it "#estimate_cost estimates the DT/USD cost for a model" do
      stub_request(:post, "#{base_url}/v1/pricing/estimate")
        .with { |req| body_of(req) == { "model" => "flux-pro", "parameters" => { "n" => 2 } } }
        .to_return(status: 200, body: { "estimated_dt" => 3.0 }.to_json, headers: json_headers)

      result = client.wallet.estimate_cost("flux-pro", n: 2)
      expect(result["estimated_dt"]).to eq(3.0)
    end
  end

  # ---------------------------------------------------------------------
  # Billing
  # ---------------------------------------------------------------------
  describe "Billing" do
    it "#list_packs returns the packs array" do
      stub_request(:get, "#{base_url}/v1/billing/packs")
        .to_return(status: 200, body: { "packs" => [{ "slug" => "starter" }, { "slug" => "pro" }] }.to_json,
                   headers: json_headers)

      result = client.billing.list_packs
      expect(result.map { |p| p["slug"] }).to eq(%w[starter pro])
    end

    it "#list_packs returns an empty array when no packs key is present" do
      stub_request(:get, "#{base_url}/v1/billing/packs")
        .to_return(status: 200, body: {}.to_json, headers: json_headers)

      expect(client.billing.list_packs).to eq([])
    end

    it "#checkout starts a checkout session for a pack" do
      stub_request(:post, "#{base_url}/v1/billing/checkout")
        .with { |req| body_of(req) == { "pack_slug" => "pro" } }
        .to_return(status: 200, body: { "checkout_url" => "https://pay.example.com/session/1" }.to_json,
                   headers: json_headers)

      result = client.billing.checkout("pro")
      expect(result["checkout_url"]).to eq("https://pay.example.com/session/1")
    end

    it "#get_invoice returns the raw binary invoice body" do
      pdf_bytes = "%PDF-1.4 fake invoice bytes"
      stub_request(:get, "#{base_url}/v1/billing/invoice/tx_123")
        .to_return(status: 200, body: pdf_bytes, headers: { "Content-Type" => "application/pdf" })

      result = client.billing.get_invoice("tx_123")
      expect(result).to eq(pdf_bytes)
    end

    it "#reconcile re-verifies recent pending checkout orders" do
      stub_request(:post, "#{base_url}/v1/billing/checkout/reconcile")
        .to_return(status: 200,
                   body: { "checked" => 2, "completed" => ["order_1", "order_2"], "dt_credited" => 1200 }.to_json,
                   headers: json_headers)

      result = client.billing.reconcile
      expect(result["checked"]).to eq(2)
      expect(result["completed"]).to eq(%w[order_1 order_2])
      expect(result["dt_credited"]).to eq(1200)
    end
  end

  # ---------------------------------------------------------------------
  # Audio
  # ---------------------------------------------------------------------
  describe "Audio" do
    it "#transcribe posts model and audio_url to /v1/audio/transcriptions" do
      stub_request(:post, "#{base_url}/v1/audio/transcriptions")
        .with { |req| body_of(req) == { "model" => "fal/speech/whisper", "audio_url" => "https://cdn.example.com/a.mp3", "timeout" => 300 } }
        .to_return(status: 200,
                   body: { "id" => "asr_1", "object" => "audio.transcription", "text" => "Hello world", "model" => "fal/speech/whisper" }.to_json,
                   headers: json_headers)

      result = client.audio.transcribe("fal/speech/whisper", "https://cdn.example.com/a.mp3")
      expect(result["text"]).to eq("Hello world")
      expect(result["object"]).to eq("audio.transcription")
    end

    it "#transcribe includes language, prompt and a custom timeout when given" do
      stub_request(:post, "#{base_url}/v1/audio/transcriptions")
        .with { |req| body_of(req) == { "model" => "fal/speech/whisper", "audio_url" => "data:audio/wav;base64,AAAA", "timeout" => 60, "language" => "en", "prompt" => "legal dictation" } }
        .to_return(status: 200, body: { "id" => "asr_2", "text" => "Transcript" }.to_json, headers: json_headers)

      result = client.audio.transcribe("fal/speech/whisper", "data:audio/wav;base64,AAAA",
                                       language: "en", prompt: "legal dictation", timeout: 60)
      expect(result["text"]).to eq("Transcript")
    end

    it "#transcribe omits language and prompt when not given" do
      stub_request(:post, "#{base_url}/v1/audio/transcriptions")
        .with { |req| body_of(req) == { "model" => "fal/speech/whisper", "audio_url" => "https://cdn.example.com/a.mp3", "timeout" => 300 } }
        .to_return(status: 200, body: { "id" => "asr_3", "text" => "T" }.to_json, headers: json_headers)

      client.audio.transcribe("fal/speech/whisper", "https://cdn.example.com/a.mp3")
    end
  end

  # ---------------------------------------------------------------------
  # Webhooks
  # ---------------------------------------------------------------------
  describe "Webhooks" do
    it "#get_config returns the current webhook configuration" do
      stub_request(:get, "#{base_url}/v1/webhooks/config")
        .to_return(status: 200, body: { "url" => "https://hooks.example.com/aiutils" }.to_json, headers: json_headers)

      result = client.webhooks.get_config
      expect(result["url"]).to eq("https://hooks.example.com/aiutils")
    end

    it "#set_config creates or replaces the webhook configuration" do
      req = { url: "https://hooks.example.com/aiutils", events: ["generation.completed"], secret: "whsec_1" }
      stub_request(:post, "#{base_url}/v1/webhooks/config")
        .with { |r| body_of(r) == { "url" => req[:url], "events" => req[:events], "secret" => req[:secret] } }
        .to_return(status: 200, body: req.transform_keys(&:to_s).to_json, headers: json_headers)

      result = client.webhooks.set_config(req)
      expect(result["url"]).to eq(req[:url])
    end

    it "#delete_config removes the webhook configuration and returns nil" do
      stub_request(:delete, "#{base_url}/v1/webhooks/config").to_return(status: 204, body: "")

      expect(client.webhooks.delete_config).to be_nil
    end

    it "#list_deliveries returns a page of deliveries" do
      stub_request(:get, "#{base_url}/v1/webhooks/deliveries")
        .with(query: { "limit" => "5" })
        .to_return(status: 200, body: { "deliveries" => [{ "id" => "del_1" }], "has_more" => false }.to_json,
                   headers: json_headers)

      result = client.webhooks.list_deliveries(limit: 5)
      expect(result["deliveries"].length).to eq(1)
    end

    it "#list_deliveries_auto_paginate walks every page" do
      stub_request(:get, "#{base_url}/v1/webhooks/deliveries")
        .with(query: {})
        .to_return(status: 200, body: {
          "deliveries" => [{ "id" => "del_1", "created_at" => "d1" }],
          "has_more" => true
        }.to_json, headers: json_headers)

      stub_request(:get, "#{base_url}/v1/webhooks/deliveries")
        .with(query: { "after" => "d1" })
        .to_return(status: 200, body: {
          "deliveries" => [{ "id" => "del_2", "created_at" => "d2" }],
          "has_more" => false
        }.to_json, headers: json_headers)

      result = client.webhooks.list_deliveries_auto_paginate
      expect(result["deliveries"].map { |d| d["id"] }).to eq(%w[del_1 del_2])
      expect(result["has_more"]).to eq(false)
    end
  end

  # ---------------------------------------------------------------------
  # Files
  # ---------------------------------------------------------------------
  describe "Files" do
    it "#list returns the files array" do
      stub_request(:get, "#{base_url}/v1/files")
        .to_return(status: 200, body: { "files" => [{ "id" => "file_1" }] }.to_json, headers: json_headers)

      result = client.files.list
      expect(result.map { |f| f["id"] }).to eq(["file_1"])
    end

    it "#list falls back to the data key when files is empty" do
      stub_request(:get, "#{base_url}/v1/files")
        .to_return(status: 200, body: { "files" => [], "data" => [{ "id" => "file_legacy" }] }.to_json,
                   headers: json_headers)

      result = client.files.list
      expect(result.map { |f| f["id"] }).to eq(["file_legacy"])
    end

    it "#upload sends the local file as multipart/form-data" do
      Tempfile.create(["aiutils_upload_spec", ".txt"]) do |tmp|
        tmp.write("hello from spec")
        tmp.flush

        stub_request(:post, "#{base_url}/v1/files")
          .to_return(status: 200, body: { "id" => "file_99", "purpose" => "fine-tune" }.to_json, headers: json_headers)

        result = client.files.upload(tmp.path, "fine-tune")
        expect(result["id"]).to eq("file_99")
        expect(result["purpose"]).to eq("fine-tune")
      end
    end

    it "#upload raises Errno::ENOENT for a missing file" do
      expect { client.files.upload("/no/such/file.txt", "fine-tune") }.to raise_error(Errno::ENOENT)
    end

    it "#artifacts sends the limit and returns the artifacts array" do
      stub_request(:get, "#{base_url}/v1/artifacts")
        .with(query: { "limit" => "50" })
        .to_return(status: 200, body: {
          "count" => 1,
          "artifacts" => [{ "id" => "file_deck_1", "question" => "Is the sky blue?" }]
        }.to_json, headers: json_headers)

      result = client.files.artifacts
      expect(result[0]["question"]).to eq("Is the sky blue?")
    end

    it "#artifacts sends a custom limit" do
      stub_request(:get, "#{base_url}/v1/artifacts")
        .with(query: { "limit" => "5" })
        .to_return(status: 200, body: { "count" => 0, "artifacts" => [] }.to_json, headers: json_headers)

      result = client.files.artifacts(limit: 5)
      expect(result).to eq([])
    end

    it "#metadata returns the full record for one file" do
      stub_request(:get, "#{base_url}/v1/files/file-1")
        .to_return(status: 200, body: {
          "id" => "file-1", "filename" => "report.pdf", "content_type" => "application/pdf",
          "bytes_stored" => 512, "bytes_original" => 1024, "compression" => "zstd",
          "checksum_sha256" => "abc123", "encrypted" => true, "created_at" => 1_750_000_000,
          "expires_at" => nil, "vaulted" => true, "project_id" => "proj-1",
          "uploaded_by_key_id" => "key-1", "purpose" => "general"
        }.to_json, headers: json_headers)

      result = client.files.metadata("file-1")
      expect(result["filename"]).to eq("report.pdf")
      expect(result["checksum_sha256"]).to eq("abc123")
      expect(result["encrypted"]).to be(true)
      expect(result["vaulted"]).to be(true)
      expect(result["expires_at"]).to be_nil
    end

    it "#download returns the raw file bytes" do
      stub_request(:get, "#{base_url}/v1/files/file-1/content")
        .to_return(status: 200, body: "%PDF-1.4 fake contents",
                   headers: { "Content-Type" => "application/pdf" })

      result = client.files.download("file-1")
      expect(result).to eq("%PDF-1.4 fake contents")
    end

    it "#delete removes the file and returns the confirmation" do
      stub_request(:delete, "#{base_url}/v1/files/file-1")
        .to_return(status: 200, body: { "id" => "file-1", "deleted" => true }.to_json, headers: json_headers)

      result = client.files.delete("file-1")
      expect(result["deleted"]).to be(true)
    end
  end

  # ---------------------------------------------------------------------
  # Tools
  # ---------------------------------------------------------------------
  describe "Tools" do
    it "#genres returns the list of tool genres" do
      stub_request(:get, "#{base_url}/v1/tools/genres")
        .to_return(status: 200, body: { "genres" => [{ "slug" => "writing" }, { "slug" => "design" }] }.to_json,
                   headers: json_headers)

      result = client.tools.genres
      expect(result.map { |g| g["slug"] }).to eq(%w[writing design])
    end

    it "#execute wraps inputs and posts to the tool's execute endpoint" do
      stub_request(:post, "#{base_url}/v1/tools/summarizer/execute")
        .with { |req| body_of(req) == { "inputs" => { "text" => "long article" } } }
        .to_return(status: 200, body: { "output" => "short summary" }.to_json, headers: json_headers)

      result = client.tools.execute("summarizer", text: "long article")
      expect(result["output"]).to eq("short summary")
    end
  end

  # ---------------------------------------------------------------------
  # Batch
  # ---------------------------------------------------------------------
  describe "Batch" do
    it "#create submits a batch of requests" do
      requests = [{ method: "POST", path: "/v1/chat/completions", body: { model: "gpt-4o" } }]
      stub_request(:post, "#{base_url}/v1/batch")
        .with { |req| body_of(req)["requests"].length == 1 }
        .to_return(status: 200, body: { "id" => "batch_1", "status" => "queued" }.to_json, headers: json_headers)

      result = client.batch.create(requests)
      expect(result["id"]).to eq("batch_1")
      expect(result["status"]).to eq("queued")
    end

    it "#status fetches the current batch state" do
      stub_request(:get, "#{base_url}/v1/batch/batch_1")
        .to_return(status: 200, body: { "id" => "batch_1", "status" => "completed" }.to_json, headers: json_headers)

      result = client.batch.status("batch_1")
      expect(result["status"]).to eq("completed")
    end
  end

  # ---------------------------------------------------------------------
  # Teams
  # ---------------------------------------------------------------------
  describe "Teams" do
    it "#create creates a new team" do
      stub_request(:post, "#{base_url}/v1/teams")
        .with { |req| body_of(req) == { "name" => "Acme Corp" } }
        .to_return(status: 200, body: { "id" => "team_1", "name" => "Acme Corp" }.to_json, headers: json_headers)

      result = client.teams.create("Acme Corp")
      expect(result["id"]).to eq("team_1")
    end

    it "#list returns all teams the developer belongs to" do
      stub_request(:get, "#{base_url}/v1/teams")
        .to_return(status: 200, body: { "teams" => [{ "id" => "team_1" }, { "id" => "team_2" }] }.to_json,
                   headers: json_headers)

      result = client.teams.list
      expect(result.map { |t| t["id"] }).to eq(%w[team_1 team_2])
    end

    it "#get fetches a single team by id" do
      stub_request(:get, "#{base_url}/v1/teams/team_1")
        .to_return(status: 200, body: { "id" => "team_1", "name" => "Acme Corp" }.to_json, headers: json_headers)

      result = client.teams.get("team_1")
      expect(result["name"]).to eq("Acme Corp")
    end

    it "#add_member defaults the role to 'member'" do
      stub_request(:post, "#{base_url}/v1/teams/team_1/members")
        .with { |req| body_of(req) == { "developer_id" => "dev_1", "role" => "member" } }
        .to_return(status: 200, body: { "developer_id" => "dev_1", "role" => "member" }.to_json, headers: json_headers)

      result = client.teams.add_member("team_1", "dev_1")
      expect(result["role"]).to eq("member")
    end

    it "#add_member accepts a custom role" do
      stub_request(:post, "#{base_url}/v1/teams/team_1/members")
        .with { |req| body_of(req) == { "developer_id" => "dev_2", "role" => "admin" } }
        .to_return(status: 200, body: { "developer_id" => "dev_2", "role" => "admin" }.to_json, headers: json_headers)

      result = client.teams.add_member("team_1", "dev_2", role: "admin")
      expect(result["role"]).to eq("admin")
    end

    it "#remove_member removes a developer and returns nil" do
      stub_request(:delete, "#{base_url}/v1/teams/team_1/members/dev_1").to_return(status: 204, body: "")

      expect(client.teams.remove_member("team_1", "dev_1")).to be_nil
    end

    it "#assign_key assigns an API key to a team" do
      stub_request(:post, "#{base_url}/v1/teams/assign-key")
        .with { |req| body_of(req) == { "key_id" => "key_1", "team_id" => "team_1" } }
        .to_return(status: 200, body: { "key_id" => "key_1", "team_id" => "team_1" }.to_json, headers: json_headers)

      result = client.teams.assign_key("key_1", "team_1")
      expect(result["team_id"]).to eq("team_1")
    end

    it "#list_keys lists the API keys assigned to a team" do
      stub_request(:get, "#{base_url}/v1/teams/team_1/keys")
        .to_return(status: 200, body: { "keys" => [{ "id" => "key_1" }, { "id" => "key_2" }] }.to_json,
                   headers: json_headers)

      result = client.teams.list_keys("team_1")
      expect(result.map { |k| k["id"] }).to eq(%w[key_1 key_2])
    end
  end

  # ---------------------------------------------------------------------
  # Usage
  # ---------------------------------------------------------------------
  describe "Usage" do
    it "#requests returns a filtered page of request logs" do
      stub_request(:get, "#{base_url}/v1/usage/requests")
        .with(query: { "limit" => "20", "model" => "gpt-4o", "status" => "429" })
        .to_return(status: 200, body: { "requests" => [{ "id" => "req_1" }], "has_more" => false }.to_json,
                   headers: json_headers)

      result = client.usage.requests(limit: 20, model: "gpt-4o", status: 429)
      expect(result["requests"].length).to eq(1)
    end

    it "#by_key defaults to a 30-day window" do
      stub_request(:get, "#{base_url}/v1/usage/by-key")
        .with(query: { "days" => "30" })
        .to_return(status: 200, body: { "keys" => [] }.to_json, headers: json_headers)

      client.usage.by_key
      expect(WebMock).to have_requested(:get, "#{base_url}/v1/usage/by-key").with(query: { "days" => "30" })
    end

    it "#analytics_daily returns daily usage analytics for a custom window" do
      stub_request(:get, "#{base_url}/v1/usage/analytics/daily")
        .with(query: { "days" => "7" })
        .to_return(status: 200, body: { "days" => [{ "date" => "2026-08-01", "requests" => 12 }] }.to_json,
                   headers: json_headers)

      result = client.usage.analytics_daily(days: 7)
      expect(result.dig("days", 0, "requests")).to eq(12)
    end

    it "#analytics_by_model returns usage grouped by model" do
      stub_request(:get, "#{base_url}/v1/usage/analytics/by-model")
        .with(query: { "days" => "30" })
        .to_return(status: 200, body: { "models" => [{ "model" => "gpt-4o", "requests" => 100 }] }.to_json,
                   headers: json_headers)

      result = client.usage.analytics_by_model
      expect(result.dig("models", 0, "model")).to eq("gpt-4o")
    end

    it "#analytics_by_provider returns usage grouped by provider" do
      stub_request(:get, "#{base_url}/v1/usage/analytics/by-provider")
        .with(query: { "days" => "30" })
        .to_return(status: 200, body: { "providers" => [{ "provider" => "openai", "requests" => 200 }] }.to_json,
                   headers: json_headers)

      result = client.usage.analytics_by_provider
      expect(result.dig("providers", 0, "provider")).to eq("openai")
    end

    it "#analytics_top_endpoints defaults the limit to 10" do
      stub_request(:get, "#{base_url}/v1/usage/analytics/top-endpoints")
        .with(query: { "days" => "30", "limit" => "10" })
        .to_return(status: 200, body: { "endpoints" => [{ "path" => "/v1/chat/completions", "requests" => 500 }] }.to_json,
                   headers: json_headers)

      result = client.usage.analytics_top_endpoints
      expect(result.dig("endpoints", 0, "path")).to eq("/v1/chat/completions")
    end
  end

  # ---------------------------------------------------------------------
  # Referrals
  # ---------------------------------------------------------------------
  describe "Referrals" do
    it "#status returns the current referral status" do
      stub_request(:get, "#{base_url}/v1/referrals")
        .to_return(status: 200, body: { "referral_code" => "REF123", "credits_earned" => 10 }.to_json,
                   headers: json_headers)

      result = client.referrals.status
      expect(result["referral_code"]).to eq("REF123")
    end

    it "#enroll enrolls the developer in the referral program" do
      stub_request(:post, "#{base_url}/v1/referrals/enroll")
        .to_return(status: 200, body: { "referral_code" => "REF123" }.to_json, headers: json_headers)

      result = client.referrals.enroll
      expect(result["referral_code"]).to eq("REF123")
    end

    it "#claim redeems a referral code" do
      stub_request(:post, "#{base_url}/v1/referrals/claim")
        .with { |req| body_of(req) == { "referral_code" => "FRIEND50" } }
        .to_return(status: 200, body: { "credited_dt" => 5 }.to_json, headers: json_headers)

      result = client.referrals.claim("FRIEND50")
      expect(result["credited_dt"]).to eq(5)
    end
  end

  # ---------------------------------------------------------------------
  # Account
  # ---------------------------------------------------------------------
  describe "Account" do
    it "#me returns the parsed account identity" do
      stub_request(:get, "#{base_url}/v1/account")
        .to_return(status: 200, body: {
          "id" => "dev_1234567890ab", "display_name" => "Ada", "account_type" => "payg"
        }.to_json, headers: json_headers)

      result = client.account.me
      expect(result["id"]).to eq("dev_1234567890ab")
      expect(result["display_name"]).to eq("Ada")
    end

    it "#profile returns the parsed profile" do
      stub_request(:get, "#{base_url}/v1/account/profile")
        .to_return(status: 200, body: { "name" => "Ada Lovelace", "email" => "ada@example.com" }.to_json,
                   headers: json_headers)

      result = client.account.profile
      expect(result["email"]).to eq("ada@example.com")
    end

    it "#audit sends filters and returns the entries array" do
      stub_request(:get, "#{base_url}/v1/audit")
        .with(query: { "limit" => "10", "resource_type" => "key", "action" => "revoke" })
        .to_return(status: 200, body: { "count" => 1, "entries" => [{ "action" => "revoke" }] }.to_json,
                   headers: json_headers)

      result = client.account.audit(resource_type: "key", action: "revoke", limit: 10)
      expect(result.map { |e| e["action"] }).to eq(["revoke"])
    end

    it "#notifications sends unread_only=true when requested" do
      stub_request(:get, "#{base_url}/v1/notifications")
        .with(query: { "limit" => "50", "unread_only" => "true" })
        .to_return(status: 200, body: {
          "count" => 1, "unread" => 1, "items" => [{ "id" => "ntf_1", "read" => false }]
        }.to_json, headers: json_headers)

      result = client.account.notifications(unread_only: true)
      expect(result["unread"]).to eq(1)
      expect(result.dig("items", 0, "id")).to eq("ntf_1")
    end

    it "#mark_notifications_read returns the number marked" do
      stub_request(:post, "#{base_url}/v1/notifications/read")
        .with { |req| body_of(req) == {} }
        .to_return(status: 200, body: { "marked" => 3 }.to_json, headers: json_headers)

      expect(client.account.mark_notifications_read).to eq(3)
    end

    it "#mark_notifications_read sends the notification_id when given" do
      stub_request(:post, "#{base_url}/v1/notifications/read")
        .with { |req| body_of(req) == { "notification_id" => "ntf_9" } }
        .to_return(status: 200, body: { "marked" => 1 }.to_json, headers: json_headers)

      expect(client.account.mark_notifications_read(notification_id: "ntf_9")).to eq(1)
    end

    it "#display_label returns the display name when set" do
      stub_request(:get, "#{base_url}/v1/account")
        .to_return(status: 200, body: { "id" => "dev_1234", "display_name" => "Ada" }.to_json, headers: json_headers)

      expect(client.account.display_label).to eq("Ada")
    end

    it "#display_label falls back to a short id prefix when unnamed" do
      stub_request(:get, "#{base_url}/v1/account")
        .to_return(status: 200, body: { "id" => "dev_1234abcd", "display_name" => nil }.to_json, headers: json_headers)

      expect(client.account.display_label).to eq("Account dev_1234")
    end
  end

  # ---------------------------------------------------------------------
  # Vault
  # ---------------------------------------------------------------------
  describe "Vault" do
    it "#tiers returns the tier catalog" do
      stub_request(:get, "#{base_url}/v1/vault/tiers")
        .to_return(status: 200, body: {
          "tiers" => [{ "name" => "vault_15", "capacity_bytes" => 15_728_640_000 }],
          "period_days" => 30
        }.to_json, headers: json_headers)

      result = client.vault.tiers
      expect(result[0]["name"]).to eq("vault_15")
    end

    it "#get returns the vault hash when present" do
      stub_request(:get, "#{base_url}/v1/vault")
        .to_return(status: 200, body: { "vault" => { "tier" => "vault_15", "active" => true } }.to_json,
                   headers: json_headers)

      result = client.vault.get
      expect(result["tier"]).to eq("vault_15")
    end

    it "#get returns nil when there is no vault" do
      stub_request(:get, "#{base_url}/v1/vault")
        .to_return(status: 200, body: { "vault" => nil }.to_json, headers: json_headers)

      expect(client.vault.get).to be_nil
    end

    it "#subscribe posts the tier and returns the subscription result" do
      stub_request(:post, "#{base_url}/v1/vault")
        .with { |req| body_of(req) == { "tier" => "vault_50" } }
        .to_return(status: 200, body: {
          "tier" => "vault_50", "status" => "active", "dt_charged" => 5000
        }.to_json, headers: json_headers)

      result = client.vault.subscribe("vault_50")
      expect(result["dt_charged"]).to eq(5000)
    end

    it "#subscribe raises ArgumentError for an unknown tier" do
      expect { client.vault.subscribe("vault_999") }
        .to raise_error(ArgumentError, /Unknown vault tier/)
    end

    it "#change_tier patches the new tier" do
      stub_request(:patch, "#{base_url}/v1/vault")
        .with { |req| body_of(req) == { "tier" => "vault_500" } }
        .to_return(status: 200, body: { "tier" => "vault_500", "status" => "active" }.to_json, headers: json_headers)

      result = client.vault.change_tier("vault_500")
      expect(result["tier"]).to eq("vault_500")
    end

    it "#change_tier raises ArgumentError for an unknown tier" do
      expect { client.vault.change_tier("vault_999") }
        .to raise_error(ArgumentError, /Unknown vault tier/)
    end

    it "#cancel deletes the subscription" do
      stub_request(:delete, "#{base_url}/v1/vault")
        .to_return(status: 200, body: { "status" => "cancelled" }.to_json, headers: json_headers)

      result = client.vault.cancel
      expect(result["status"]).to eq("cancelled")
    end

    it "#resume posts to the resume endpoint" do
      stub_request(:post, "#{base_url}/v1/vault/resume")
        .to_return(status: 200, body: { "status" => "active" }.to_json, headers: json_headers)

      result = client.vault.resume
      expect(result["status"]).to eq("active")
    end

    it "#charges sends the limit and returns the charges array" do
      stub_request(:get, "#{base_url}/v1/vault/charges")
        .with(query: { "limit" => "50" })
        .to_return(status: 200, body: { "count" => 1, "charges" => [{ "amount_dt" => 2000 }] }.to_json,
                   headers: json_headers)

      result = client.vault.charges
      expect(result[0]["amount_dt"]).to eq(2000)
    end
  end

  # ---------------------------------------------------------------------
  # RAG
  # ---------------------------------------------------------------------
  describe "Rag" do
    it "#create_collection posts name, kind and description" do
      stub_request(:post, "#{base_url}/v1/rag/collections")
        .with { |req| body_of(req) == { "name" => "docs", "kind" => "user", "description" => nil } }
        .to_return(status: 200, body: { "name" => "docs", "kind" => "user" }.to_json, headers: json_headers)

      result = client.rag.create_collection("docs")
      expect(result["name"]).to eq("docs")
    end

    it "#list_collections returns the collections array" do
      stub_request(:get, "#{base_url}/v1/rag/collections")
        .to_return(status: 200, body: { "collections" => [{ "name" => "docs" }], "total" => 1 }.to_json,
                   headers: json_headers)

      result = client.rag.list_collections
      expect(result[0]["name"]).to eq("docs")
    end

    it "#delete_collection deletes by name" do
      stub_request(:delete, "#{base_url}/v1/rag/collections/docs")
        .to_return(status: 200, body: { "deleted" => true, "collection" => "docs" }.to_json, headers: json_headers)

      result = client.rag.delete_collection("docs")
      expect(result["deleted"]).to eq(true)
    end

    it "#ingest posts content and defaults" do
      stub_request(:post, "#{base_url}/v1/rag/ingest")
        .with { |req| body_of(req) == {
          "collection" => "docs", "content" => "text", "title" => nil,
          "source_type" => "text", "source_ref" => nil, "kind" => "user", "meta" => nil
        } }
        .to_return(status: 200, body: { "chunks" => 3, "skipped" => false }.to_json, headers: json_headers)

      result = client.rag.ingest(collection: "docs", content: "text")
      expect(result["chunks"]).to eq(3)
    end

    it "#search posts the query and returns the results" do
      stub_request(:post, "#{base_url}/v1/rag/search")
        .with { |req| body_of(req) == {
          "query" => "blue sky", "collection" => nil, "top_k" => 5,
          "semantic_weight" => 0.7, "rerank" => false, "include_self_learning" => false
        } }
        .to_return(status: 200, body: {
          "results" => [{ "chunk" => "The sky is blue", "score" => 0.92 }],
          "count" => 1, "query" => "blue sky"
        }.to_json, headers: json_headers)

      result = client.rag.search("blue sky")
      expect(result[0]["chunk"]).to eq("The sky is blue")
    end

    it "#corpora sends family and samples query params" do
      stub_request(:get, "#{base_url}/v1/rag/corpora")
        .with(query: { "family" => "legal", "samples" => "true" })
        .to_return(status: 200, body: { "corpora" => [{ "name" => "us-code", "family" => "legal" }] }.to_json,
                   headers: json_headers)

      result = client.rag.corpora(family: "legal", samples: true)
      expect(result[0]["name"]).to eq("us-code")
    end

    it "#search_corpora posts the chosen corpora" do
      stub_request(:post, "#{base_url}/v1/rag/corpora/search")
        .with { |req| body_of(req) == {
          "query" => "negligence", "corpora" => ["us-code"], "top_k" => 8, "min_similarity" => 0.0
        } }
        .to_return(status: 200, body: { "hits" => [{ "passage" => "..." }], "count" => 1 }.to_json,
                   headers: json_headers)

      result = client.rag.search_corpora("negligence", corpora: ["us-code"])
      expect(result["count"]).to eq(1)
    end

    it "#search_corpora raises ArgumentError for an empty corpora list" do
      expect { client.rag.search_corpora("negligence", corpora: []) }
        .to raise_error(ArgumentError, /must not be empty/)
    end

    it "#list_documents filters by collection" do
      stub_request(:get, "#{base_url}/v1/rag/documents")
        .with(query: { "collection" => "docs" })
        .to_return(status: 200, body: { "documents" => [{ "id" => "doc_1" }], "total" => 1 }.to_json,
                   headers: json_headers)

      result = client.rag.list_documents(collection: "docs")
      expect(result[0]["id"]).to eq("doc_1")
    end

    it "#delete_document deletes a document by id" do
      stub_request(:delete, "#{base_url}/v1/rag/documents/doc_1")
        .to_return(status: 200, body: { "deleted" => true, "document_id" => "doc_1" }.to_json, headers: json_headers)

      result = client.rag.delete_document("doc_1")
      expect(result["deleted"]).to eq(true)
    end
  end
end
