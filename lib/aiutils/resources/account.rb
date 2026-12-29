# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the authenticated developer's account identity,
    # audit trail, and notifications.
    class Account
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Returns the identity of the API key's owner.
      #
      # @return [Hash] the parsed account identity.
      def me
        @transport.request(:get, "/v1/account")
      end

      # Returns the signed-in user's profile.
      #
      # @return [Hash] the parsed account profile.
      def profile
        @transport.request(:get, "/v1/account/profile")
      end

      # Returns this account's audit trail — state changes with access, money,
      # data, or recovery consequences.
      #
      # @param resource_type [String, nil] filter by resource type.
      # @param action [String, nil] filter by action.
      # @param limit [Integer] the maximum number of entries to return.
      # @return [Array<Hash>] the audit entries.
      def audit(resource_type: nil, action: nil, limit: 100)
        query = { limit: limit, resource_type: resource_type, action: action }.compact
        result = @transport.request(:get, "/v1/audit", query: query)
        result["entries"] || []
      end

      # Returns this developer's notifications, newest first.
      #
      # @param unread_only [Boolean] only unread notifications when true.
      # @param limit [Integer] the maximum number of notifications to return.
      # @return [Hash] `{ "count" => ..., "unread" => ..., "items" => [...] }`.
      def notifications(unread_only: false, limit: 50)
        query = { limit: limit, unread_only: unread_only ? true : nil }.compact
        @transport.request(:get, "/v1/notifications", query: query)
      end

      # Marks one notification read, or all of them.
      #
      # @param notification_id [String, nil] mark one notification read; omit to mark all.
      # @return [Integer] the number of notifications marked read.
      def mark_notifications_read(notification_id: nil)
        body = notification_id ? { notification_id: notification_id } : {}
        result = @transport.request(:post, "/v1/notifications/read", body: body)
        result["marked"]
      end

      # A short human-readable label for this account.
      #
      # @return [String] the display name, or "Account <id prefix>" when unset.
      def display_label
        account = me
        name = (account["display_name"] || "").strip
        return name unless name.empty?

        identifier = account["id"].to_s
        identifier.empty? ? "Account" : "Account #{identifier[0, 8]}"
      end
    end
  end
end
