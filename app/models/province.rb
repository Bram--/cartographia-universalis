# app/models/province.rb
class Province < ApplicationRecord
  enum :province_size, { small: 0, large: 1 }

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