# frozen_string_literal: true

class Area < ApplicationRecord
  # polygon_coordinates stores array of [x, y] pairs
  # Coordinates are normalized to 0-1000 range and should be scaled to actual map dimensions
  # e.g. [[0, 0], [100, 0], [100, 100], [0, 100], [0, 0]]
  belongs_to :religion_1444, class_name: "Religion", optional: true
  belongs_to :religion_1618, class_name: "Religion", optional: true
  belongs_to :trade_node, optional: true
  has_many :provinces, dependent: :nullify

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

  def polygon_center
    return nil if polygon_coordinates.blank?

    # polygon_coordinates is an array of [x, y]
    coords = polygon_coordinates.is_a?(String) ? JSON.parse(polygon_coordinates) : polygon_coordinates
    return nil if coords.empty?

    # Calculate average x and average y
    avg_x = coords.map { |p| p[0] }.sum / coords.size.to_f
    avg_y = coords.map { |p| p[1] }.sum / coords.size.to_f

    [ avg_x.round, avg_y.round ]
  end
end
