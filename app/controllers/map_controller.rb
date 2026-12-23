class MapController < ApplicationController
  before_action :verify_internal_request, only: [ :data ]

  def index; end

  def data
    cache_key = [
      "map_data/v2",
      Sea.all.cache_key_with_version,
      Area.all.cache_key_with_version,
      Realm.all.cache_key_with_version,
      TradeNode.all.cache_key_with_version,
      Province.all.cache_key_with_version
    ]

    # Rails 8 defaults to Solid Cache which handles large payloads well.
    json_data = Rails.cache.fetch(cache_key, expires_in: 24.hours) do
      {
        seas: serialize_seas,
        areas: serialize_areas,
        realms: serialize_realms,
        trade_nodes: serialize_trade_nodes,
        provinces: serialize_provinces
      }
    end

    render json: json_data
  end

  private

  # ── Seas ──────────────────────────────────────────
  def serialize_seas
    Sea.all.map do |s|
      {
        id: s.id,
        name: s.name,
        x: s.verified_x,
        y: s.verified_y,
        trade_protection_slots: s.trade_protection_slots
      }
    end
  end

  # ── Areas ─────────────────────────────────────────
  def serialize_areas
    Area.includes(:religion_1444, :religion_1618, :provinces).find_each.map do |a|
      {
        id: a.id,
        name: a.name,
        polygon_coordinates: a.polygon_coordinates,
        provinces: a.provinces.size,
        is_electoral_area: a.is_electoral_area,
        religion_1444: serialize_religion(a.religion_1444),
        religion_1618: serialize_religion(a.religion_1618)
      }
    end
  end

  # ── Realms ────────────────────────────────────────
  def serialize_realms
    Realm.includes(:capital_area, :provinces_1444, :provinces_1618).with_attached_shield_image.find_each.map do |r|
      {
        id: r.id,
        name: r.name,
        shield_base64: realm_shield_base64(r, :thumb),
        tax_income_1444: r.tax_income(1444),
        tax_income_1618: r.tax_income(1618),
        capital_area: r.capital_area ? {
          id: r.capital_area.id,
          name: r.capital_area.name,
          polygon_coordinates: r.capital_area.polygon_coordinates
        } : nil,
        provinces_1444: r.provinces_1444.map do |province|
          { id: province.id, name: province.name }
        end,
        provinces_1618: r.provinces_1618.map do |province|
          { id: province.id, name: province.name }
        end
      }
    end
  end

  # ── Trade Nodes ───────────────────────────────────
  def serialize_trade_nodes
    TradeNode.all.map do |tn|
      {
        id: tn.id,
        name: tn.name,
        is_maritime: tn.is_maritime,
        x: tn.verified_x || tn.ai_x,
        y: tn.verified_y || tn.ai_y
      }
    end
  end

  # ── Provinces ─────────────────────────────────────
  def serialize_provinces
    Province.includes(:area, :owner_realm_1444, :owner_realm_1618).find_each.map do |p|
      {
        id: p.id,
        name: p.name,
        x: p.verified_x || p.ai_x,
        y: p.verified_y || p.ai_y,
        size_1444: p.province_size_1444,
        size_1618: p.province_size_1618,
        has_port: p.has_port,
        is_gold_province: p.is_gold_province,
        is_island_province: p.is_island_province,
        area: p.area ? { id: p.area.id, name: p.area.name } : nil,
        owner_1444: p.owner_realm_1444 ? { id: p.owner_realm_1444.id, name: p.owner_realm_1444.name } : nil,
        owner_1618: p.owner_realm_1618 ? { id: p.owner_realm_1618.id, name: p.owner_realm_1618.name } : nil
      }
    end
  end

  # ── Helpers ───────────────────────────────────────
  def serialize_religion(rel)
    return nil unless rel
    {
      name: rel.name,
      group: rel.group,
      color: rel.color,
      icon_base64: religion_icon_base64(rel, :thumb)
    }
  end

  def realm_shield_base64(realm, variant_key = :thumb)
    return nil unless realm&.shield_image&.attached?
    variant = realm.shield_image.variant(variant_key).processed
    encoded_image = Base64.strict_encode64(variant.download)

    "data:#{variant.content_type};base64,#{encoded_image}"
  rescue StandardError => e
    Rails.logger.error "Base64 encoding failed for Realm #{realm.id}: #{e.message}"
    nil
  end

  def religion_icon_base64(religion, variant_key = :thumb)
    return nil unless religion&.icon_image&.attached?
    variant = religion.icon_image.variant(variant_key).processed
    encoded_image = Base64.strict_encode64(variant.download)

    "data:#{variant.content_type};base64,#{encoded_image}"
  rescue => e
    Rails.logger.error "Base64 encoding failed for Religion #{religion.id}: #{e.message}"
    nil
  end

  def verify_internal_request
    unless request.headers["X-Internal-App-ID"] == Rails.application.credentials.internal_app_id
      render json: { error: "Forbidden" }, status: :forbidden
      return
    end

    allowed_origin = Rails.env.production? ? "universalis.board-law.com" : "localhost:3000"
    unless request.headers["Host"] == allowed_origin
      render json: { error: "Forbidden" }, status: :forbidden
    end
  end
end
