class TradeNode < ApplicationRecord
  include Locatable

  validates :name, presence: true, uniqueness: true
end