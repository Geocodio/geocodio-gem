# frozen_string_literal: true

require 'spec_helper'
require 'webmock/rspec'
require 'tmpdir'

# API errors raise Geocodio::Error, and balance headers are kept on the client.
# The API is stubbed throughout.
RSpec.describe Geocodio::Gem, "errors and balance" do
  let(:geocodio) { Geocodio::Gem.new("test-key") }

  around do |example|
    VCR.turned_off { example.run }
  end

  def stub_api(body, status: 200, headers: {})
    body = body.to_json unless body.is_a?(String)
    stub_request(:any, %r{\Ahttps://api\.geocod\.io/v2\.2/})
      .to_return(status: status, body: body, headers: { "Content-Type" => "application/json" }.merge(headers))
  end

  def error_from
    yield
    raise "expected Geocodio::Error"
  rescue Geocodio::Error => error
    error
  end

  describe "errors" do
    it "raises with every field of a string error" do
      stub_api({
        "error" => "You are out of credits.",
        "code" => "credits_exhausted",
        "reference" => "https://example.com/reference",
        "resets_at" => "2027-01-01T00:00:00Z",
        "action_url" => "https://example.com/action",
        "_warnings" => ["The field congress is not recognized. Did you mean cd?"]
      }, status: 403)

      error = error_from { geocodio.geocode(["1109 N Highland St"]) }

      expect(error.message).to eq("You are out of credits.")
      expect(error.status).to eq(403)
      expect(error.code).to eq("credits_exhausted")
      expect(error.reference).to eq("https://example.com/reference")
      expect(error.resets_at).to eq("2027-01-01T00:00:00Z")
      expect(error.action_url).to eq("https://example.com/action")
      expect(error.warnings).to eq(["The field congress is not recognized. Did you mean cd?"])
    end

    it "leaves fields the API did not send as nil, with no warnings" do
      stub_api({ "error" => "Could not geocode address.", "code" => "unable_to_geocode" }, status: 422)

      error = error_from { geocodio.geocode(["nowhere"]) }

      expect(error.code).to eq("unable_to_geocode")
      expect([error.reference, error.resets_at, error.action_url]).to eq([nil, nil, nil])
      expect(error.warnings).to eq([])
    end

    it "uses the message when error is an object" do
      stub_api({
        "message" => "The name field is required.",
        "error" => { "name" => ["The name field is required."] },
        "code" => "validation_failed"
      }, status: 422)

      error = error_from { geocodio.createDistanceMatrixJob("Job", 1, 2) }

      expect(error.message).to eq("The name field is required.")
      expect(error.code).to eq("validation_failed")
    end

    it "raises for an HTML rate limit page" do
      stub_api("<html><body>429</body></html>", status: 429, headers: { "Content-Type" => "text/html" })

      error = error_from { geocodio.geocode(["a", "b"]) }

      expect(error.message).to eq("Too many requests")
      expect(error.status).to eq(429)
      expect(error.code).to be_nil
    end

    it "raises with the status for any other body that is not JSON" do
      stub_api("<html>Bad gateway</html>", status: 502)

      error = error_from { geocodio.getAllLists }

      expect(error.message).to eq("Request failed with status 502")
      expect(error.status).to eq(502)
    end

    it "raises instead of a parser error when a successful body is not JSON" do
      stub_api("<html></html>")

      error = error_from { geocodio.getList(1) }

      expect(error.message).to eq("Invalid JSON in response with status 200")
      expect(error.status).to eq(200)
    end

    it "passes an unknown code through unchanged" do
      stub_api({ "error" => "Something new.", "code" => "brand_new_code" }, status: 400)

      expect(error_from { geocodio.distance("1,2", ["3,4"]) }.code).to eq("brand_new_code")
    end

    it "does not raise for a failed item in a batch" do
      stub_api({ "results" => [{ "query" => "a", "response" => { "error" => "No match", "code" => "unable_to_geocode" } }] })

      response = geocodio.geocode(["a", "b"])

      expect(response["results"][0]["response"]["code"]).to eq("unable_to_geocode")
    end
  end

  describe "downloads" do
    before { stub_api({ "error" => "Not found", "code" => "not_found" }, status: 404) }

    it "raises from downloadList" do
      expect { geocodio.downloadList(1) }.to raise_error(Geocodio::Error, "Not found")
    end

    it "raises from downloadDistanceMatrixJob and writes no file" do
      Dir.mktmpdir do |directory|
        path = File.join(directory, "results.json")

        expect { geocodio.downloadDistanceMatrixJob(1, path) }.to raise_error(Geocodio::Error)
        expect(File.exist?(path)).to be(false)
      end
    end
  end

  describe "#balance" do
    let(:balance_headers) do
      {
        "X-Included-Lookups-Remaining" => "100",
        "X-Credits-Remaining" => "0",
        "X-Usage-Limit-Remaining" => "2500",
        "X-Usage-Reset" => "2027-01-01T00:00:00Z"
      }
    end

    let(:balance) do
      {
        included_lookups_remaining: 100,
        credits_remaining: 0,
        usage_limit_remaining: 2500,
        usage_reset: "2027-01-01T00:00:00Z"
      }
    end

    it "is nil until a response carries a balance header" do
      stub_api({ "results" => [] })
      expect(geocodio.balance).to be_nil

      geocodio.geocode(["a"])

      expect(geocodio.balance).to be_nil
    end

    it "reads the balance headers" do
      stub_api({ "results" => [] }, headers: balance_headers)

      geocodio.geocode(["a"])

      expect(geocodio.balance).to eq(balance)
    end

    it "keeps the balance after a response without the headers, including one that raises" do
      stub_api({ "results" => [] }, headers: balance_headers)
      geocodio.geocode(["a"])

      stub_api({ "results" => [] })
      geocodio.geocode(["a"])
      stub_api({ "error" => "Out of credits", "code" => "credits_exhausted" }, status: 403)
      expect { geocodio.geocode(["a"]) }.to raise_error(Geocodio::Error)

      expect(geocodio.balance).to eq(balance)
    end

    it "replaces the whole balance, with nil for values the response did not include" do
      stub_api({ "results" => [] }, headers: balance_headers)
      geocodio.geocode(["a"])

      stub_api({ "error" => "No match", "code" => "unable_to_geocode" }, status: 422,
                                                                        headers: { "X-Credits-Remaining" => "5" })
      expect { geocodio.geocode(["a"]) }.to raise_error(Geocodio::Error)

      expect(geocodio.balance).to eq(
        included_lookups_remaining: nil,
        credits_remaining: 5,
        usage_limit_remaining: nil,
        usage_reset: nil
      )
    end
  end
end
