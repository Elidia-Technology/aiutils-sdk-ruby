# frozen_string_literal: true

require_relative "../internal/sse_parser"

module AiUtils
  module Resources
    # Provides access to the async media generation API.
    class Generations
      DEFAULT_TIMEOUT = 300
      POLL_INTERVAL = 3

      # Reports whether a generation status is still in progress. The gateway
      # vocabulary is "queued" / "running"; "processing" is the pre-E4 alias and
      # is accepted so a client polling an older gateway keeps working.
      #
      # @param status [Object] the status field of a generation response.
      # @return [Boolean] true while the generation is still running.
      def self.inflight?(status)
        %w[queued running processing].include?(status)
      end

      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Starts a generation. If `wait_for_completion` is truthy in the request
      # and the initial response status is in flight ("queued" / "running"),
      # this polls {#get} every 3 seconds until the status reaches a terminal
      # state ("completed", "failed", "timeout", "cancelled") or the timeout
      # elapses.
      #
      # @param request [Hash] the generation request, e.g.
      #   `{ model: "...", parameters: {...}, wait_for_completion: true, timeout: 120 }`.
      # @return [Hash] the (possibly polled) generation response.
      def create(request)
        body = request.dup
        timeout = body[:timeout] || body["timeout"]
        timeout = DEFAULT_TIMEOUT if timeout.nil? || timeout <= 0
        body[:timeout] = timeout

        result = @transport.request(:post, "/v1/generations", body: body)

        wait = body[:wait_for_completion] || body["wait_for_completion"]
        if wait && Generations.inflight?(result["status"])
          deadline = Time.now + timeout
          while Time.now < deadline
            sleep(POLL_INTERVAL)
            result = get(result["id"])
            break unless Generations.inflight?(result["status"])
          end
        end

        result
      end

      # Fetches the current state of a generation by ID.
      #
      # @param id [String] the generation ID.
      # @return [Hash] the generation response.
      def get(id)
        @transport.request(:get, "/v1/generations/#{id}")
      end

      # Opens an SSE stream of progress events for a generation.
      #
      # @param id [String] the generation ID.
      # @return [Enumerator] a lazy enumerator of decoded progress event Hashes.
      def stream(id)
        raw = @transport.request_stream(:get, "/v1/generations/#{id}/stream")
        AiUtils::Internal::SseParser.each_event(raw)
      end
    end
  end
end
