# frozen_string_literal: true

class Religion < ApplicationRecord
  # --- UI / Icons ---
  has_one_attached :icon_image do |attachable|
    attachable.variant :thumb, resize_to_limit: [ 32, 32 ]
    attachable.variant :full, resize_to_limit: [ 64, 64 ]
  end

  validates :icon_image, content_type: { in: %w[image/png image/jpeg image/svg+xml image/webp], message: "must be PNG, JPEG, SVG, or WebP" },
            size: { less_than: 2.megabytes, message: "must be less than 2MB" },
            if: -> { icon_image.attached? }

  has_many :areas_as_1444_religion, class_name: "Area", foreign_key: :religion_1444_id, dependent: :nullify
  has_many :areas_as_1618_religion, class_name: "Area", foreign_key: :religion_1618_id, dependent: :nullify

  validates :name, presence: true, uniqueness: true

  # Group religions by their group for select menus
  scope :ordered_by_group, -> { order(:group, :name) }
end
