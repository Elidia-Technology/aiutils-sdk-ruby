# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the teams API.
    class Teams
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Creates a new team owned by the calling developer.
      #
      # @param name [String] the team name.
      # @return [Hash] the parsed team.
      def create(name)
        @transport.request(:post, "/v1/teams", body: { name: name })
      end

      # Returns all teams the developer belongs to.
      #
      # @return [Array<Hash>] the list of teams.
      def list
        result = @transport.request(:get, "/v1/teams")
        result["teams"] || []
      end

      # Fetches a single team by ID.
      #
      # @param team_id [String] the team ID.
      # @return [Hash] the parsed team.
      def get(team_id)
        @transport.request(:get, "/v1/teams/#{team_id}")
      end

      # Adds a developer to a team with the given role.
      #
      # @param team_id [String] the team ID.
      # @param dev_id [String] the developer ID to add.
      # @param role [String] the role to assign (defaults to "member").
      # @return [Hash, nil] the parsed response body, if any.
      def add_member(team_id, dev_id, role: "member")
        @transport.request(:post, "/v1/teams/#{team_id}/members", body: { developer_id: dev_id, role: role })
      end

      # Removes a developer from a team.
      #
      # @param team_id [String] the team ID.
      # @param dev_id [String] the developer ID to remove.
      # @return [nil]
      def remove_member(team_id, dev_id)
        @transport.request(:delete, "/v1/teams/#{team_id}/members/#{dev_id}")
        nil
      end

      # Assigns an existing API key to a team.
      #
      # @param key_id [String] the API key ID.
      # @param team_id [String] the team ID.
      # @return [Hash, nil] the parsed response body, if any.
      def assign_key(key_id, team_id)
        @transport.request(:post, "/v1/teams/assign-key", body: { key_id: key_id, team_id: team_id })
      end

      # Lists the API keys assigned to a team.
      #
      # @param team_id [String] the team ID.
      # @return [Array<Hash>] the list of team API keys.
      def list_keys(team_id)
        result = @transport.request(:get, "/v1/teams/#{team_id}/keys")
        result["keys"] || []
      end
    end
  end
end
