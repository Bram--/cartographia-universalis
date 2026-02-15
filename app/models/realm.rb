# frozen_string_literal: true

class Realm < ApplicationRecord
  TAX_RATES = { "small" => 1, "large" => 2 }.freeze

  has_one_attached :shield_image do |attachable|
    attachable.variant :thumb, resize_to_limit: [ 32, 32 ]
    attachable.variant :full, resize_to_limit: [ 64, 64 ]
  end
  after_save :process_shield_variant

  belongs_to :capital_area, class_name: "Area", optional: true

  has_many :provinces_1444, class_name: "Province", foreign_key: "owner_realm_1444_id", dependent: :nullify
  has_many :provinces_1618, class_name: "Province", foreign_key: "owner_realm_1618_id", dependent: :nullify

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

  def process_shield_variant
    return unless shield_image.attached?
    shield_image.variant(resize_to_limit: [ 32, 32 ]).processed
  end

  def tax_income(era)
    public_send("provinces_#{era}").sum do |province|
      size = province.public_send("province_size_#{era}")
      TAX_RATES.fetch(size, 0)
    end
  end
end
