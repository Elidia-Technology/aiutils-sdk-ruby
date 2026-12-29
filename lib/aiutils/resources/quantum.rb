# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the quantum computing APIs: backend catalogue,
    # circuit submission, circuit retrieval, and QUBO annealing.
    class Quantum
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Lists quantum backends with real availability and billing model.
      #
      # Each entry carries `is_available` and a `cost_model` (`local` is free;
      # `pennylane` / `braket` are paid per shot).
      #
      # @return [Hash] the parsed backend catalogue response.
      def backends
        @transport.request(:get, "/v1/quantum/backends")
      end

      # Runs a portable circuit on the chosen backend.
      #
      # Each gate is `{ "type" => "h", "targets" => [0] }`. Allowed types: `h`,
      # `x`, `rx`, `ry`, `rz`, `cx`, `zz` — `rx`/`ry`/`rz`/`zz` take an `angle`;
      # `cx`/`zz` take two targets `[control, target]`. Qubit 0 is the rightmost
      # bit of a counts key (`"01"` = qubit 0 = 1).
      #
      # @param gates [Array<Hash>] the circuit gates.
      # @param num_qubits [Integer] number of qubits.
      # @param backend [String] the backend name (default "local").
      # @param measurements [Array<Integer>, nil] measured qubits (default []).
      # @param shots [Integer] number of shots (default 1024).
      # @param seed [Integer] the random seed (default 0).
      # @return [Hash] the parsed circuit job response.
      # @raise [AiUtils::Errors::ApiError] on a malformed gate (HTTP 422).
      # @raise [AiUtils::Errors::ProviderError] on an unavailable backend (HTTP 503).
      def submit_circuit(gates, num_qubits, backend: "local", measurements: nil, shots: 1024, seed: 0)
        body = {
          backend: backend,
          num_qubits: num_qubits,
          gates: gates,
          measurements: measurements || [],
          shots: shots,
          seed: seed
        }
        @transport.request(:post, "/v1/quantum/circuits", body: body)
      end

      # Fetches a submitted circuit job (status, counts, dt_consumed).
      #
      # @param id [String] the job ID.
      # @return [Hash] the parsed circuit job response.
      def get_circuit(id)
        @transport.request(:get, "/v1/quantum/circuits/#{id}")
      end

      # Solves a QUBO (min x^T Q x) on the QAOA engine.
      #
      # Runs the local QAOA engine only — a non-`local` backend is rejected with 422.
      #
      # @param qubo [Array<Array<Numeric>>] the QUBO matrix.
      # @param backend [String] the backend name (default "local").
      # @param p [Integer] the QAOA depth (default 1).
      # @param top_k [Integer] number of best solutions to return (default 1).
      # @return [Hash] the parsed annealing job response.
      # @raise [AiUtils::Errors::ApiError] for a non-local backend (HTTP 422).
      def anneal(qubo, backend: "local", p: 1, top_k: 1)
        body = { backend: backend, qubo: qubo, p: p, top_k: top_k }
        @transport.request(:post, "/v1/quantum/anneal", body: body)
      end
    end
  end
end
