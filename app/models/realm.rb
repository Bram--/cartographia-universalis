# app/models/realm.rb
class Realm < ApplicationRecord
  has_one_attached :shield_image
  belongs_to :capital_area, class_name: "Area", optional: true

  has_many :provinces_as_1444_owner, class_name: "Province", foreign_key: :owner_realm_1444_id, dependent: :nullify
  has_many :provinces_as_1618_owner, class_name: "Province", foreign_key: :owner_realm_1618_id, dependent: :nullify

  validates :name, presence: true, uniqueness: true
  validates :shield_image, content_type: { in: %w[image/png image/jpeg image/svg+xml image/webp], message: "must be PNG, JPEG, SVG, or WebP" },
            size: { less_than: 2.megabytes, message: "must be less than 2MB" },
            if: -> { shield_image.attached? }

  # Prefer Active Storage attachment, fall back to legacy URL
  def shield_url
    if shield_image.attached?
      shield_image
    elsif shield_image_url.present?
      shield_image_url
    end
  end
end