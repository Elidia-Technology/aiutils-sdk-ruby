# frozen_string_literal: true

require_relative "../internal/sse_parser"

module AiUtils
  module Resources
    # Provides access to the chat completions API.
    class ChatCompletions
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Sends a chat completion request and returns the full response.
      #
      # @param request [Hash, nil] the chat request, e.g.
      #   `{ model: "gpt-4o", messages: [{ role: "user", content: "Hi" }] }`.
      #   May also be passed directly as keyword arguments, e.g.
      #   `create(model: "gpt-4o", messages: [...])`.
      #   A truthy `stream` flag is rejected: the gateway answers
      #   `POST /v1/chat/completions` with SSE when `stream` is true, and
      #   `create` parses a single JSON reply. Use `#stream` instead.
      # @param response_format [Hash, nil] optional OpenAI JSON mode, e.g.
      #   `{ type: "json_object" }`. Passed through to OpenAI-compatible
      #   providers that support it; Anthropic ignores it (no native JSON mode).
      # @return [Hash] the parsed chat completion response.
      # @raise [ArgumentError] if a truthy `stream` flag is provided.
      def create(request = nil, response_format: nil, **rest)
        body = (request || {}).merge(rest)
        if body[:stream]
          raise ArgumentError,
                "create(stream=true) is not supported: the gateway answers POST /v1/chat/completions " \
                "with SSE when stream is true, and create() parses a single JSON reply. " \
                "Use #stream instead."
        end
        body[:response_format] = response_format if response_format
        @transport.request(:post, "/v1/chat/completions", body: body)
      end

      # Sends a chat completion request and streams the response as
      # server-sent chunks.
      #
      # @param request [Hash, nil] the chat request (the `stream` flag is set
      #   automatically). May also be passed directly as keyword arguments.
      # @param response_format [Hash, nil] optional OpenAI JSON mode, e.g.
      #   `{ type: "json_object" }`. Passed through to OpenAI-compatible
      #   providers that support it; Anthropic ignores it (no native JSON mode).
      # @return [Enumerator] a lazy enumerator of decoded chat stream chunk Hashes.
      def stream(request = nil, response_format: nil, **rest)
        body = (request || {}).merge(rest)
        body[:stream] = true
        body[:response_format] = response_format if response_format
        raw = @transport.request_stream(:post, "/v1/chat/completions/stream", body: body)
        AiUtils::Internal::SseParser.each_event(raw)
      end
    end
  end
end
