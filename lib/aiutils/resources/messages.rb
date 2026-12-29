# frozen_string_literal: true

require "json"

module AiUtils
  module Resources
    # Provides access to the Anthropic Messages API (Anthropic-compatible).
    #
    # Mirrors the Anthropic Messages wire format so an Anthropic-protocol client
    # can point at the gateway: a top-level +system+ string, +messages+ whose
    # content is a string or a list of content blocks, a required +max_tokens+,
    # and a Message object response (+content+ blocks, +stop_reason+, +usage+).
    class Messages
      # Anthropic Messages optionals that are omitted from the request body
      # unless the caller actually supplies them (mirrors the Anthropic shape,
      # which has no default for these and must not send +null+).
      OPTIONAL_KEYS = %i[system temperature top_p top_k stop_sequences].freeze

      # A single parsed Anthropic SSE event: the event name (e.g.
      # +message_start+, +content_block_delta+) and the decoded JSON payload.
      SseEvent = Struct.new(:event, :data)

      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Creates a message (Anthropic Messages API, non-streaming) and returns
      # the parsed Message object.
      #
      # @param request [Hash, nil] the Anthropic request, e.g.
      #   `{ model: "claude-haiku-4-5", max_tokens: 256,
      #      messages: [{ role: "user", content: "Hi" }] }`.
      #   May also be passed directly as keyword arguments, e.g.
      #   `create(model: "claude-haiku-4-5", max_tokens: 256, messages: [...])`.
      # @return [Hash] the parsed Anthropic Message object (id, type, role,
      #   model, content, stop_reason, stop_sequence, usage).
      def create(request = nil, **rest)
        body = (request || {}).merge(rest)
        compact_optionals!(body)
        @transport.request(:post, "/v1/messages", body: body)
      end

      # Streams a message via the Anthropic SSE event sequence.
      #
      # The +stream+ flag is set automatically. Each yielded event is an
      # {SseEvent} with +event+ (e.g. +message_start+, +content_block_start+,
      # +content_block_delta+, +content_block_stop+, +message_delta+,
      # +message_stop+) and +data+ (the decoded JSON payload).
      #
      # @param request [Hash, nil] the Anthropic request (the +stream+ flag is
      #   set automatically). May also be passed directly as keyword arguments.
      # @return [Enumerator] a lazy enumerator of {SseEvent} structs.
      def stream(request = nil, **rest)
        body = (request || {}).merge(rest)
        body[:stream] = true
        compact_optionals!(body)
        raw = @transport.request_stream(:post, "/v1/messages/stream", body: body)
        self.class.each_event(raw)
      end

      # Parses a complete Anthropic SSE body and yields each event as an
      # {SseEvent} (event name + decoded payload). Comment lines (starting with
      # `:`), blank lines, and lines that fail to parse as JSON are skipped
      # transparently; a terminal `data: [DONE]` sentinel stops parsing.
      #
      # @param raw_body [String] the full SSE response body.
      # @yieldparam sse_event [SseEvent] each parsed event.
      # @return [Enumerator, void] an Enumerator when called without a block.
      def self.each_event(raw_body)
        return enum_for(:each_event, raw_body) unless block_given?

        event_name = nil
        raw_body.each_line do |line|
          line = line.chomp
          next if line.empty? || line.start_with?(":")

          if line.start_with?("event:")
            event_name = line.sub(/\Aevent:\s?/, "").strip
            next
          end

          next unless line.start_with?("data:")

          data_str = line.sub(/\Adata:\s?/, "")
          break if data_str == "[DONE]"

          begin
            payload = JSON.parse(data_str)
          rescue JSON::ParserError
            next
          end

          # Anthropic SSE pairs each "event:" with the following "data:". If
          # the event line is missing, derive the name from the payload's own
          # "type" field.
          name = event_name || payload["type"].to_s
          yield SseEvent.new(name, payload)
          event_name = nil
        end
      end

      private

      def compact_optionals!(body)
        OPTIONAL_KEYS.each { |key| body.delete(key) if body[key].nil? }
      end
    end
  end
end
