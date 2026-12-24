class Location < ApplicationRecord
  belongs_to :user

  normalizes :note, with: ->(note) { note.delete("\0").strip }

  validates :latitude, numericality: { in: -90..90 }, on: :create
  validates :longitude, numericality: { in: -180..180 }, on: :create
  validates :note, length: { maximum: 255 }

  scope :mapped, -> { where.not(latitude: nil).where.not(longitude: nil) }

  def look_up_address
    self.address = ReverseGeocoder.address_at(latitude, longitude)
  end

  # "350 5th Avenue, New York, New York 10118" has the street "350 5th Avenue".
  def street
    address.partition(", ").first
  end

  def area
    address.partition(", ").last
  end

  def stamp
    MapStamp.at(latitude, longitude) if latitude && longitude
  end
end
