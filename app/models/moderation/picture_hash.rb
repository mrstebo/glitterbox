# A fingerprint of a picture that survives small changes: resizing,
# re-saving as a JPEG, a different compression level. A normal hash (like
# SHA-256) changes completely if one pixel changes; this one barely moves.
#
# It's a "difference hash" (dHash): shrink the picture to 9×8 pixels in grey,
# then for each pixel ask "is the one to its right brighter?". That's 64 yes/no
# answers, so 64 bits, written as 16 hex characters. Two fingerprints a few
# bits apart are almost certainly the same picture.
#
# Real platforms use stronger versions of the same idea (Microsoft's PhotoDNA,
# Meta's PDQ), with lists of fingerprints of known illegal images from
# organisations like the IWF and NCMEC. This one is for the demo in the
# moderation post, with our own cartoons standing in for the real thing.
module Moderation::PictureHash
  SAME_PICTURE = 6 # bits that can differ for two pictures to count as the same

  module_function

  def fingerprint(path)
    image = Vips::Image.new_from_file(path.to_s, access: :sequential)
    image = image.flatten(background: [ 255, 255, 255 ]) if image.has_alpha?
    grey = image.colourspace(:b_w).thumbnail_image(9, height: 8, size: :force)
    rows = grey.to_a.map { |row| row.map(&:first) }

    bits = rows.flat_map { |row| row.each_cons(2).map { |left, right| right > left ? 1 : 0 } }
    bits.join.to_i(2).to_s(16).rjust(16, "0")
  end

  # How many of the 64 bits differ.
  def distance(one, other) = (one.to_i(16) ^ other.to_i(16)).to_s(2).count("1")

  def same_picture?(one, other) = distance(one, other) <= SAME_PICTURE
end
