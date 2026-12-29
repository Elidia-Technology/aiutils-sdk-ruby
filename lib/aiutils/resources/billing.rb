# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to DT top-up packs and checkout/invoicing.
    class Billing
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Returns the available DT top-up packs.
      #
      # @return [Array<Hash>] the list of billing packs.
      def list_packs
        result = @transport.request(:get, "/v1/billing/packs")
        result["packs"] || []
      end

      # Starts a checkout session for the given pack.
      #
      # @param pack_slug [String] the slug of the pack to purchase.
      # @return [Hash] the parsed checkout response.
      def checkout(pack_slug)
        @transport.request(:post, "/v1/billing/checkout", body: { pack_slug: pack_slug })
      end

      # Downloads the PDF invoice for a transaction.
      #
      # @param tx_id [String] the transaction ID.
      # @return [String] the raw (binary) invoice document.
      def get_invoice(tx_id)
        @transport.request_raw(:get, "/v1/billing/invoice/#{tx_id}")
      end

      # Re-verifies the caller's recent pending checkout orders (last 7 days).
      #
      # Recovers a payment whose modal callback never ran (tab closed) and whose
      # Cashfree webhook was lost: the console calls this when the Billing page
      # loads. Each order is verified in its own savepoint, so one failure cannot
      # roll back another order's credit. Idempotent, like {#checkout}.
      #
      # @return [Hash] `{ "checked" => Integer, "completed" => [String], "dt_credited" => Integer }`.
      def reconcile
        @transport.request(:post, "/v1/billing/checkout/reconcile")
      end
    end
  end
end
