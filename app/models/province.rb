class Province < ApplicationRecord
  attribute :province_size_1444, :integer, default: 0
  attribute :province_size_1618, :integer, default: 0

  enum :province_size_1444, { small: 0, large: 1 }, prefix: :size_1444
  enum :province_size_1618, { small: 0, large: 1 }, prefix: :size_1618

  belongs_to :area
  belongs_to :owner_realm_1444, class_name: "Realm", optional: true
  belongs_to :owner_realm_1618, class_name: "Realm", optional: true

  before_validation :sync_1618_size, if: :province_size_1444_changed?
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

  private

  def sync_1618_size
    # Check if 1618 is at default (0) or was previously synced to 1444
    if province_size_1618_before_type_cast == 0 || province_size_1618_was == province_size_1444_was
      self.province_size_1618 = province_size_1444
    end
  end
end
