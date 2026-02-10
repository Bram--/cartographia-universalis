class Area < ApplicationRecord
  # polygon_coordinates stores array of [x, y] pairs
  # Coordinates are normalized to 0-1000 range and should be scaled to actual map dimensions
  # e.g. [[0, 0], [100, 0], [100, 100], [0, 100], [0, 0]]
  #
  belongs_to :religion_1444, class_name: "Religion", optional: true
  belongs_to :religion_1618, class_name: "Religion", optional: true
  belongs_to :trade_node, optional: true
  has_many :provinces, dependent: :destroy

  validates :name, presence: true, uniqueness: true

  def self.all_polygons_except(area_id)
    where.not(id: area_id)
    .where.not(polygon_coordinates: nil)
    .pluck(:name, :polygon_coordinates)
    .map { |name, coords| { name: name, points: coords } }
  end

  def religion_in_year(year)
    case year
    when 1444 then religion_1444
    when 1618 then religion_1618
    end
  end
end