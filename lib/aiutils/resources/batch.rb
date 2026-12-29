# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the batch API.
    class Batch
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Submits a batch of requests for asynchronous processing.
      #
      # @param requests [Array<Hash>] a list of `{ method:, path:, body: }` items.
      # @return [Hash] the parsed batch response.
      def create(requests)
        @transport.request(:post, "/v1/batch", body: { requests: requests })
      end

      # Fetches the current status and results of a batch.
      #
      # @param batch_id [String] the batch ID.
      # @return [Hash] the parsed batch response.
      def status(batch_id)
        @transport.request(:get, "/v1/batch/#{batch_id}")
      end
    end
  end
end
