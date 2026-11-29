# Tools for trying out the friend graph at a size the seeds never reach:
# making a big made-up network, timing SQL against Neo4j, and six degrees of
# separation. For development only (see lib/tasks/friend_graph.rake).
module FriendGraphLab
  USERNAME_PREFIX = "member-"

  def self.members = Profile.where("username LIKE ?", "#{USERNAME_PREFIX}%")
end
