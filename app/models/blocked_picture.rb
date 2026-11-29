# A picture that must never be shown, stored only as its fingerprint (see
# Moderation::PictureHash). We never keep the picture itself.
class BlockedPicture < ApplicationRecord
  validates :fingerprint, format: { with: /\A\h{16}\z/ }

  def self.matching(fingerprint)
    # Fingerprints are compared bit by bit, so check them all. A real list
    # would be far bigger and use an index built for this (like a BK-tree).
    find_each.find { Moderation::PictureHash.same_picture?(it.fingerprint, fingerprint) }
  end
end
