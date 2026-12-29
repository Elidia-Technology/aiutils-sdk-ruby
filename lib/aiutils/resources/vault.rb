# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the file vault subscription, its tiers, and the DT
    # charge history against the vault.
    class Vault
      VALID_TIERS = %w[vault_15 vault_50 vault_500].freeze

      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Returns the purchasable vault tiers and their prices.
      #
      # @return [Array<Hash>] the purchasable tiers.
      def tiers
        result = @transport.request(:get, "/v1/vault/tiers")
        result["tiers"]
      end

      # Returns this account's vault, or nil when there is none.
      #
      # @return [Hash, nil] the parsed vault, or nil.
      def get
        result = @transport.request(:get, "/v1/vault")
        result["vault"]
      end

      # Starts a vault subscription, or reactivates a read-only one.
      #
      # @param tier [String] the tier to subscribe to (vault_15, vault_50, vault_500).
      # @return [Hash] the parsed subscription result.
      # @raise [ArgumentError] if the tier is not one of the valid tiers.
      def subscribe(tier)
        validate_tier!(tier)
        @transport.request(:post, "/v1/vault", body: { tier: tier })
      end

      # Moves to a different tier. Upgrades are prorated; downgrades never delete.
      #
      # @param tier [String] the new tier.
      # @return [Hash] the parsed tier-change result.
      # @raise [ArgumentError] if the tier is not one of the valid tiers.
      def change_tier(tier)
        validate_tier!(tier)
        @transport.request(:patch, "/v1/vault", body: { tier: tier })
      end

      # Stops the subscription renewing. Files are never deleted by this.
      #
      # @return [Hash] the parsed cancellation result.
      def cancel
        @transport.request(:delete, "/v1/vault")
      end

      # Undoes a cancellation that has not taken effect yet.
      #
      # @return [Hash] the parsed resume result.
      def resume
        @transport.request(:post, "/v1/vault/resume")
      end

      # Returns every DT movement against this account's vault.
      #
      # @param limit [Integer] the maximum number of charges to return.
      # @return [Array<Hash>] the DT movements against this vault.
      def charges(limit: 50)
        result = @transport.request(:get, "/v1/vault/charges", query: { limit: limit })
        result["charges"]
      end

      private

      def validate_tier!(tier)
        return if VALID_TIERS.include?(tier)

        raise ArgumentError,
              "Unknown vault tier #{tier.inspect}. Valid tiers: #{VALID_TIERS.join(', ')}"
      end
    end
  end
end
