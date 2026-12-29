# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the referrals API.
    class Referrals
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Returns the developer's current referral status.
      #
      # @return [Hash] the parsed referral status.
      def status
        @transport.request(:get, "/v1/referrals")
      end

      # Enrolls the developer in the referral program.
      #
      # @return [Hash] the parsed enrollment result.
      def enroll
        @transport.request(:post, "/v1/referrals/enroll")
      end

      # Redeems a referral code for the developer.
      #
      # @param code [String] the referral code to claim.
      # @return [Hash] the parsed claim result.
      def claim(code)
        @transport.request(:post, "/v1/referrals/claim", body: { referral_code: code })
      end
    end
  end
end
