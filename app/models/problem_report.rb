# frozen_string_literal: true

class ProblemReport < ApplicationRecord
  TYPES = [ "Realm", "Province", "Sea", "Trade Node", "Area", "Other" ].freeze

  validates :reported_type, inclusion: { in: TYPES }

  scope :unresolved, -> { where(resolved_at: nil) }
end
