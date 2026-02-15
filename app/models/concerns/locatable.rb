# frozen_string_literal: true

# app/models/concerns/locatable.rb
module Locatable
  extend ActiveSupport::Concern

  def x
    verified_x || ai_x
  end

  def y
    verified_y || ai_y
  end

  def verified?
    verified_at.present?
  end

  def verify!(x:, y:)
    update!(verified_x: x, verified_y: y, verified_at: Time.current)
  end

  def coordinates
    [ x, y ] if x && y
  end
end
