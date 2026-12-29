# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the webhooks API.
    class Webhooks
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Fetches the current webhook configuration.
      #
      # @return [Hash] the parsed webhook configuration.
      def get_config
        @transport.request(:get, "/v1/webhooks/config")
      end

      # Creates or replaces the webhook configuration.
      #
      # @param req [Hash] `{ url:, events: [...], secret: }`.
      # @return [Hash] the parsed webhook configuration.
      def set_config(req)
        @transport.request(:post, "/v1/webhooks/config", body: req)
      end

      # Removes the webhook configuration.
      #
      # @return [nil]
      def delete_config
        @transport.request(:delete, "/v1/webhooks/config")
        nil
      end

      # Lists webhook deliveries.
      #
      # @param limit [Integer, nil] the maximum number of deliveries to return.
      # @param after [String, nil] a cursor (delivery `created_at`) to page after.
      # @return [Hash] the parsed delivery list, with `"deliveries"` and `"has_more"` keys.
      def list_deliveries(limit: nil, after: nil)
        fetch_deliveries(limit: limit, after: after)
      end

      # Walks every page of webhook deliveries using the last delivery's
      # `created_at` as the pagination cursor.
      #
      # @param limit [Integer, nil] the page size to request on each call.
      # @return [Hash] `{ "deliveries" => [...], "has_more" => false }`.
      def list_deliveries_auto_paginate(limit: nil)
        all = []
        after = nil
        loop do
          page = fetch_deliveries(limit: limit, after: after)
          deliveries = page["deliveries"] || []
          all.concat(deliveries)
          break if !page["has_more"] || deliveries.empty?

          after = deliveries.last["created_at"]
        end
        { "deliveries" => all, "has_more" => false }
      end

      private

      def fetch_deliveries(limit:, after:)
        query = { limit: limit, after: after }.compact
        @transport.request(:get, "/v1/webhooks/deliveries", query: query)
      end
    end
  end
end
