# frozen_string_literal: true

require "spec_helper"
require "json"

RSpec.describe "Anthropic Messages" do
  let(:api_key) { "ak-test-abc123def456" }
  let(:base_url) { AiUtils::Internal::HttpTransport::DEFAULT_BASE_URL }
  let(:client) { AiUtils::Client.new(api_key, max_retries: 0) }

  def json_headers
    { "Content-Type" => "application/json" }
  end

  def body_of(request)
    JSON.parse(request.body)
  end

  def message_response
    {
      "id" => "msg_001",
      "type" => "message",
      "role" => "assistant",
      "model" => "claude-haiku-4-5",
      "content" => [{ "type" => "text", "text" => "Hi there" }],
      "stop_reason" => "end_turn",
      "stop_sequence" => nil,
      "usage" => { "input_tokens" => 3, "output_tokens" => 2 }
    }
  end

  describe AiUtils::Resources::Messages do
    it "is exposed on the client as a Messages instance" do
      expect(client.messages).to be_a(AiUtils::Resources::Messages)
    end

    describe "#create" do
      it "sends the Anthropic shape and returns the parsed Message hash" do
        stub_request(:post, "#{base_url}/v1/messages")
          .with { |req| body_of(req) == {
            "model" => "claude-haiku-4-5", "max_tokens" => 256,
            "messages" => [{ "role" => "user", "content" => "Hi" }]
          } }
          .to_return(status: 200, body: message_response.to_json, headers: json_headers)

        result = client.messages.create(
          model: "claude-haiku-4-5", max_tokens: 256,
          messages: [{ role: "user", content: "Hi" }]
        )
        expect(result["id"]).to eq("msg_001")
        expect(result["type"]).to eq("message")
        expect(result["role"]).to eq("assistant")
        expect(result["model"]).to eq("claude-haiku-4-5")
        expect(result["content"]).to eq([{ "type" => "text", "text" => "Hi there" }])
        expect(result["stop_reason"]).to eq("end_turn")
        expect(result["stop_sequence"]).to be_nil
        expect(result["usage"]).to eq("input_tokens" => 3, "output_tokens" => 2)
      end

      it "accepts a request hash as the first argument" do
        stub_request(:post, "#{base_url}/v1/messages")
          .with { |req| body_of(req) == {
            "model" => "claude-haiku-4-5", "max_tokens" => 256,
            "messages" => [{ "role" => "user", "content" => "Hi" }]
          } }
          .to_return(status: 200, body: message_response.to_json, headers: json_headers)

        result = client.messages.create(
          { model: "claude-haiku-4-5", max_tokens: 256, messages: [{ role: "user", content: "Hi" }] }
        )
        expect(result["id"]).to eq("msg_001")
      end

      it "forwards the optional Anthropic fields when given" do
        stub_request(:post, "#{base_url}/v1/messages")
          .with { |req| body_of(req) == {
            "model" => "claude-haiku-4-5", "max_tokens" => 256,
            "messages" => [{ "role" => "user", "content" => [{ "type" => "text", "text" => "Hi" }] }],
            "system" => "You are helpful.", "temperature" => 0.5,
            "top_p" => 0.9, "top_k" => 40, "stop_sequences" => ["END"]
          } }
          .to_return(status: 200, body: message_response.to_json, headers: json_headers)

        client.messages.create(
          model: "claude-haiku-4-5", max_tokens: 256,
          messages: [{ role: "user", content: [{ type: "text", text: "Hi" }] }],
          system: "You are helpful.", temperature: 0.5, top_p: 0.9,
          top_k: 40, stop_sequences: ["END"]
        )
      end

      it "omits absent optional fields from the body" do
        stub_request(:post, "#{base_url}/v1/messages")
          .with { |req| body_of(req) == {
            "model" => "claude-haiku-4-5", "max_tokens" => 256,
            "messages" => [{ "role" => "user", "content" => "Hi" }]
          } }
          .to_return(status: 200, body: message_response.to_json, headers: json_headers)

        client.messages.create(
          model: "claude-haiku-4-5", max_tokens: 256,
          messages: [{ role: "user", content: "Hi" }]
        )
      end

      it "propagates AuthenticationError on 401" do
        stub_request(:post, "#{base_url}/v1/messages")
          .to_return(status: 401, body: { error: { message: "bad key" } }.to_json, headers: json_headers)

        expect { client.messages.create(model: "claude-haiku-4-5", max_tokens: 256, messages: []) }
          .to raise_error(AiUtils::Errors::AuthenticationError)
      end
    end

    describe "#stream" do
      let(:anthropic_sse) do
        "event: message_start\n" \
          "data: {\"type\":\"message_start\",\"message\":{\"id\":\"msg_s\"}}\n\n" \
          "event: content_block_start\n" \
          "data: {\"type\":\"content_block_start\",\"index\":0,\"content_block\":{\"type\":\"text\",\"text\":\"\"}}\n\n" \
          "event: content_block_delta\n" \
          "data: {\"type\":\"content_block_delta\",\"index\":0,\"delta\":{\"type\":\"text_delta\",\"text\":\"Hello\"}}\n\n" \
          "event: content_block_delta\n" \
          "data: {\"type\":\"content_block_delta\",\"index\":0,\"delta\":{\"type\":\"text_delta\",\"text\":\" world\"}}\n\n" \
          "event: content_block_stop\n" \
          "data: {\"type\":\"content_block_stop\",\"index\":0}\n\n" \
          "event: message_delta\n" \
          "data: {\"type\":\"message_delta\",\"delta\":{\"stop_reason\":\"end_turn\",\"stop_sequence\":null},\"usage\":{\"output_tokens\":7}}\n\n" \
          "event: message_stop\n" \
          "data: {\"type\":\"message_stop\"}\n\n"
      end

      it "sets stream:true and yields the Anthropic SSE event sequence" do
        stub_request(:post, "#{base_url}/v1/messages/stream")
          .with { |req| body_of(req)["stream"] == true }
          .to_return(status: 200, body: anthropic_sse, headers: { "Content-Type" => "text/event-stream" })

        events = client.messages.stream(
          model: "claude-haiku-4-5", max_tokens: 256,
          messages: [{ role: "user", content: "Hi" }]
        ).to_a

        expect(events).to all(be_a(AiUtils::Resources::Messages::SseEvent))
        names = events.map(&:event)
        expect(names.first).to eq("message_start")
        expect(names).to include("content_block_start")
        expect(names.count("content_block_delta")).to eq(2)
        expect(names).to include("content_block_stop")
        expect(names).to include("message_delta")
        expect(names.last).to eq("message_stop")

        deltas = events.select { |ev| ev.event == "content_block_delta" }
        expect(deltas[0].data.dig("delta", "text")).to eq("Hello")
        expect(deltas[1].data.dig("delta", "text")).to eq(" world")

        expect(events[0].data.dig("message", "id")).to eq("msg_s")
        expect(events[5].data.dig("delta", "stop_reason")).to eq("end_turn")
      end

      it "accepts a request hash as the first argument" do
        stub_request(:post, "#{base_url}/v1/messages/stream")
          .with { |req| body_of(req)["stream"] == true }
          .to_return(status: 200, body: anthropic_sse, headers: { "Content-Type" => "text/event-stream" })

        events = client.messages.stream(
          { model: "claude-haiku-4-5", max_tokens: 256, messages: [{ role: "user", content: "Hi" }] }
        ).to_a
        expect(events.last.event).to eq("message_stop")
      end

      it "derives the event name from the payload type when the event line is absent" do
        raw = "data: {\"type\":\"content_block_delta\",\"delta\":{\"type\":\"text_delta\",\"text\":\"Hi\"}}\n\n"
        stub_request(:post, "#{base_url}/v1/messages/stream")
          .to_return(status: 200, body: raw, headers: { "Content-Type" => "text/event-stream" })

        events = client.messages.stream(model: "claude-haiku-4-5", max_tokens: 256, messages: []).to_a
        expect(events.length).to eq(1)
        expect(events[0].event).to eq("content_block_delta")
        expect(events[0].data.dig("delta", "text")).to eq("Hi")
      end

      it "propagates AuthenticationError on a non-200 response" do
        stub_request(:post, "#{base_url}/v1/messages/stream")
          .to_return(status: 401, body: { error: { message: "bad key" } }.to_json, headers: json_headers)

        expect { client.messages.stream(model: "claude-haiku-4-5", max_tokens: 256, messages: []).to_a }
          .to raise_error(AiUtils::Errors::AuthenticationError)
      end
    end
  end
end
