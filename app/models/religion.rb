class Religion < ApplicationRecord
  has_many :areas_as_1444_religion, class_name: "Area", foreign_key: :religion_1444_id, dependent: :nullify
  has_many :areas_as_1618_religion, class_name: "Area", foreign_key: :religion_1618_id, dependent: :nullify

  validates :name, presence: true, uniqueness: true

  # Group religions by their group for select menus
  scope :ordered_by_group, -> { order(:group, :name) }
end