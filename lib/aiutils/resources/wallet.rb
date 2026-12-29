# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the DT wallet balance and transaction history.
    class Wallet
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Returns the current wallet balance.
      #
      # @return [Hash] the parsed wallet balance.
      def balance
        @transport.request(:get, "/v1/wallet/balance")
      end

      # Returns a page of wallet transaction history.
      #
      # @param limit [Integer, nil] the maximum number of transactions to return.
      # @param after [String, nil] a cursor (transaction `created_at`) to page after.
      # @return [Hash] the parsed transaction list, with `"transactions"` and `"has_more"` keys.
      def transactions(limit: nil, after: nil)
        fetch_transactions(limit: limit, after: after)
      end

      # Walks every page of transaction history using the last transaction's
      # `created_at` as the pagination cursor, returning the full accumulated
      # list with `"has_more"` set to false.
      #
      # @param limit [Integer, nil] the page size to request on each call.
      # @return [Hash] `{ "transactions" => [...], "has_more" => false }`.
      def transactions_auto_paginate(limit: nil)
        all = []
        after = nil
        loop do
          page = fetch_transactions(limit: limit, after: after)
          txs = page["transactions"] || []
          all.concat(txs)
          break if !page["has_more"] || txs.empty?

          after = txs.last["created_at"]
        end
        { "transactions" => all, "has_more" => false }
      end

      # Configures the low-balance alert threshold in DT.
      #
      # @param dt [Numeric] the threshold, in DT.
      # @return [Hash, nil] the parsed response body, if any.
      def set_alert_threshold(dt)
        @transport.request(:post, "/v1/wallet/alert-threshold", body: { threshold_dt: dt })
      end

      # Estimates the DT/USD cost of running a model with the given parameters.
      #
      # @param model [String] the model ID.
      # @param params [Hash] the model parameters to estimate cost for.
      # @return [Hash] the parsed pricing estimate.
      def estimate_cost(model, params = {})
        @transport.request(:post, "/v1/pricing/estimate", body: { model: model, parameters: params })
      end

      private

      def fetch_transactions(limit:, after:)
        query = { limit: limit, after: after }.compact
        @transport.request(:get, "/v1/wallet/transactions", query: query)
      end
    end
  end
end
