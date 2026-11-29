require "net/http"

# Runs Cypher on Neo4j through its HTTP Query API: one POST per query, with
# the parameters sent separately (never pasted into the Cypher).
class Neo4jClient
  class Error < StandardError; end

  def initialize(url, database: "neo4j", open_timeout: 1, read_timeout: 5)
    @uri = URI(url)
    @endpoint = URI.join(url, "/db/#{database}/query/v2")
    @open_timeout = open_timeout
    @read_timeout = read_timeout
  end

  # Returns the rows as hashes, e.g. [{ "id" => 1, "mutual" => 3 }].
  def query(statement, **parameters)
    body = post(statement:, parameters:)
    fields = body.dig("data", "fields")
    body.dig("data", "values").map { fields.zip(it).to_h }
  end

  private
    def post(payload)
      request = Net::HTTP::Post.new(@endpoint, "Content-Type" => "application/json", "Accept" => "application/json")
      request.basic_auth(URI.decode_www_form_component(@uri.user.to_s), URI.decode_www_form_component(@uri.password.to_s))
      request.body = payload.to_json

      response = Net::HTTP.start(@endpoint.host, @endpoint.port, use_ssl: @endpoint.scheme == "https",
        open_timeout: @open_timeout, read_timeout: @read_timeout) { it.request(request) }
      body = JSON.parse(response.body.presence || "{}")

      if (errors = body["errors"]).present?
        raise Error, errors.map { it["message"] }.join("; ")
      elsif !response.is_a?(Net::HTTPSuccess)
        raise Error, "Neo4j answered #{response.code}"
      end

      body
    rescue SystemCallError, IOError, Timeout::Error, SocketError, JSON::ParserError => error
      raise Error, "couldn't reach Neo4j (#{error.class})"
    end
end
