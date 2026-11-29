# Asks the graph database, and if it's down or slow, asks SQL instead. The
# friends page should still work when Neo4j doesn't.
class FriendGraph::WithFallback
  def initialize(primary, fallback)
    @primary = primary
    @fallback = fallback
  end

  def suggestion_rows(...) = attempt(:suggestion_rows, ...)
  def path_ids(...) = attempt(:path_ids, ...)

  private
    def attempt(method, ...)
      @primary.public_send(method, ...)
    rescue Neo4jClient::Error => error
      Rails.logger.warn("FriendGraph: #{error.message}, so asking SQL instead")
      @fallback.public_send(method, ...)
    end
end
