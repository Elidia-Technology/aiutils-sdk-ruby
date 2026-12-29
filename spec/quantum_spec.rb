# frozen_string_literal: true

require "spec_helper"

RSpec.describe AiUtils::Resources::Quantum do
  let(:base_url) { AiUtils::Internal::HttpTransport::DEFAULT_BASE_URL }
  let(:client) { AiUtils::Client.new("ak-test-abc123def456", max_retries: 0) }

  def json_headers
    { "Content-Type" => "application/json" }
  end

  def body_of(request)
    JSON.parse(request.body)
  end

  describe "#backends" do
    it "returns the parsed backend catalogue with availability and cost model" do
      stub_request(:get, "#{base_url}/v1/quantum/backends")
        .to_return(status: 200, body: {
          "backends" => [
            { "name" => "local", "label" => "Local Simulator", "type" => "local",
              "is_available" => true, "cost_model" => { "billing" => "free", "description" => "Free" } }
          ],
          "count" => 1
        }.to_json, headers: json_headers)

      result = client.quantum.backends
      expect(result["count"]).to eq(1)
      expect(result.dig("backends", 0, "name")).to eq("local")
      expect(result.dig("backends", 0, "is_available")).to be(true)
      expect(result.dig("backends", 0, "cost_model", "billing")).to eq("free")
    end
  end

  describe "#submit_circuit" do
    it "posts the circuit body to /v1/quantum/circuits and returns the job with counts" do
      gates = [{ "type" => "h", "targets" => [0] }, { "type" => "cx", "targets" => [0, 1] }]
      stub_request(:post, "#{base_url}/v1/quantum/circuits")
        .with { |req| body_of(req) == {
          "backend" => "local", "num_qubits" => 2, "gates" => gates,
          "measurements" => [], "shots" => 1024, "seed" => 0
        } }
        .to_return(status: 200, body: {
          "job_id" => "job_1", "status" => "completed", "backend" => "local",
          "dt_reserved" => 10, "dt_consumed" => 10,
          "result" => { "counts" => { "00" => 512, "11" => 512 } }
        }.to_json, headers: json_headers)

      result = client.quantum.submit_circuit(gates, 2)
      expect(result["job_id"]).to eq("job_1")
      expect(result["status"]).to eq("completed")
      expect(result.dig("result", "counts")).to eq({ "00" => 512, "11" => 512 })
    end

    it "forwards an explicit backend, measurements, shots and seed" do
      stub_request(:post, "#{base_url}/v1/quantum/circuits")
        .with { |req| body_of(req) == {
          "backend" => "pennylane", "num_qubits" => 1,
          "gates" => [{ "type" => "rx", "targets" => [0], "angle" => 0.5 }],
          "measurements" => [0], "shots" => 2048, "seed" => 42
        } }
        .to_return(status: 200, body: { "job_id" => "job_2", "status" => "queued" }.to_json,
                   headers: json_headers)

      result = client.quantum.submit_circuit(
        [{ type: "rx", targets: [0], angle: 0.5 }], 1,
        backend: "pennylane", measurements: [0], shots: 2048, seed: 42
      )
      expect(result["status"]).to eq("queued")
    end
  end

  describe "#get_circuit" do
    it "fetches a circuit job by id" do
      stub_request(:get, "#{base_url}/v1/quantum/circuits/job_7")
        .to_return(status: 200, body: {
          "id" => "job_7", "backend_id" => "local", "status" => "completed",
          "dt_reserved" => 5, "dt_consumed" => 5, "result" => { "counts" => { "0" => 1024 } }
        }.to_json, headers: json_headers)

      result = client.quantum.get_circuit("job_7")
      expect(result["id"]).to eq("job_7")
      expect(result["status"]).to eq("completed")
      expect(result["dt_consumed"]).to eq(5)
    end
  end

  describe "#anneal" do
    it "posts the QUBO to /v1/quantum/anneal" do
      stub_request(:post, "#{base_url}/v1/quantum/anneal")
        .with { |req| body_of(req) == {
          "backend" => "local", "qubo" => [[-1, 2], [2, -1]], "p" => 1, "top_k" => 1
        } }
        .to_return(status: 200, body: {
          "job_id" => "anneal_1", "status" => "completed", "backend" => "local",
          "result" => { "solutions" => [{ "sample" => "00", "energy" => -1.0 }] }
        }.to_json, headers: json_headers)

      result = client.quantum.anneal([[-1, 2], [2, -1]])
      expect(result["job_id"]).to eq("anneal_1")
      expect(result.dig("result", "solutions", 0, "energy")).to eq(-1.0)
    end

    it "forwards p and top_k" do
      stub_request(:post, "#{base_url}/v1/quantum/anneal")
        .with { |req| body_of(req) == {
          "backend" => "local", "qubo" => [[1, 0], [0, 1]], "p" => 2, "top_k" => 3
        } }
        .to_return(status: 200, body: { "job_id" => "anneal_2" }.to_json, headers: json_headers)

      client.quantum.anneal([[1, 0], [0, 1]], p: 2, top_k: 3)
    end
  end

  describe "error surface" do
    it "surfaces a 422 invalid_parameters as an ApiError" do
      stub_request(:post, "#{base_url}/v1/quantum/circuits")
        .to_return(status: 422, body: { "error" => { "code" => "invalid_parameters" } }.to_json,
                   headers: json_headers)

      expect { client.quantum.submit_circuit([{ type: "bad", targets: [0] }], 1) }
        .to raise_error(AiUtils::Errors::ApiError) do |e|
          expect(e.status_code).to eq(422)
        end
    end
  end
end
