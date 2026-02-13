# frozen_string_literal: true
class MapController < ApplicationController
  def index; end

  def data
    render json: {
      seas:        serialize_seas,
      areas:       serialize_areas,
      realms:      serialize_realms,
      trade_nodes: serialize_trade_nodes,
      provinces:   serialize_provinces
    }
  end

  private

  # ── Seas ──────────────────────────────────────────
  def serialize_seas
    Sea.all.map do |s|
      {
        id:   s.id,
        name: s.name,
        x:    s.verified_x,
        y:    s.verified_y,
        trade_protection_slots: s.trade_protection_slots
      }
    end
  end

  # ── Areas ─────────────────────────────────────────
  def serialize_areas
    Area.includes(:religion_1444, :religion_1618, :provinces).map do |a|
      {
        id:                  a.id,
        name:                a.name,
        polygon_coordinates: a.polygon_coordinates,
        provinces:           a.provinces.size,
        is_electoral_area:   a.is_electoral_area,
        religion_1444:       serialize_religion(a.religion_1444),
        religion_1618:       serialize_religion(a.religion_1618)
      }
    end
  end

  # ── Realms ────────────────────────────────────────
  def serialize_realms
    Realm.includes(:capital_area).with_attached_shield_image.map do |r|
    {
        id:               r.id,
        name:             r.name,
        shield_base64:    realm_shield_base64(r, :thumb),
        capital_area:     r.capital_area ? {
          id:                  r.capital_area.id,
          name:                r.capital_area.name,
          polygon_coordinates: r.capital_area.polygon_coordinates
        } : nil
      }
    end
  end

  # ── Trade Nodes ───────────────────────────────────
  def serialize_trade_nodes
    TradeNode.all.map do |tn|
      {
        id:          tn.id,
        name:        tn.name,
        is_maritime: tn.is_maritime,
        x:           tn.verified_x || tn.ai_x,
        y:           tn.verified_y || tn.ai_y
      }
    end
  end

  # ── Provinces ─────────────────────────────────────
  def serialize_provinces
    Province.includes(:area, :owner_realm_1444, :owner_realm_1618).map do |p|
      {
        id:                 p.id,
        name:               p.name,
        x:                  p.verified_x || p.ai_x,
        y:                  p.verified_y || p.ai_y,
        size_1444:          p.province_size_1444,
        size_1618:          p.province_size_1618,
        has_port:           p.has_port,
        is_gold_province:   p.is_gold_province,
        is_island_province: p.is_island_province,
        area:               p.area ? { id: p.area.id, name: p.area.name } : nil,
        owner_1444:         p.owner_realm_1444 ? { id: p.owner_realm_1444.id, name: p.owner_realm_1444.name } : nil,
        owner_1618:         p.owner_realm_1618 ? { id: p.owner_realm_1618.id, name: p.owner_realm_1618.name } : nil
      }
    end
  end

  # ── Helpers ───────────────────────────────────────
  def serialize_religion(rel)
    return nil unless rel
    { name: rel.name, group: rel.group, color: rel.color }
  end

  def realm_shield_base64(realm, variant_key = :thumb)
    return nil unless realm&.shield_image&.attached?

    # Identify or generate the variant
    # variant_key can be a symbol (:thumb) or a hash ({ resize_to_limit: [32, 32] })
    variant = realm.shield_image.variant(variant_key).processed

    # .download fetches the binary directly from storage (disk or S3)
    # strict_encode64 prevents adding unnecessary newlines
    encoded_image = Base64.strict_encode64(variant.download)

    "data:#{variant.content_type};base64,#{encoded_image}"
  rescue => e
    # Fallback or log if something goes wrong with processing/downloading
    Rails.logger.error "Base64 encoding failed for Realm #{realm.id}: #{e.message}"
    nil
  end
end
