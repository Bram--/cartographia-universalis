# frozen_string_literal: true

class Sea < ApplicationRecord
  validates :name, presence: true, uniqueness: true
  validates :trade_protection_slots, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  # Ensure coords are within the known map bounds if applicable
  validates :verified_x, numericality: { only_integer: true }, allow_nil: true
  validates :verified_y, numericality: { only_integer: true }, allow_nil: true
end
