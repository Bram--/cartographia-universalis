# frozen_string_literal: true

class Province < ApplicationRecord
  attribute :province_size_1444, :integer, default: 0
  attribute :province_size_1618, :integer, default: 0

  enum :province_size_1444, { none: nil, small: 0, large: 1 }, prefix: :size_1444
  enum :province_size_1618, { none: nil, small: 0, large: 1 }, prefix: :size_1618

  belongs_to :area
  belongs_to :owner_realm_1444, class_name: "Realm", optional: true
  belongs_to :owner_realm_1618, class_name: "Realm", optional: true

  validates :name, presence: true, uniqueness: true

  def verified?
    verified_at.present?
  end

  def x
    verified_x || ai_x
  end

  def y
    verified_y || ai_y
  end
end
