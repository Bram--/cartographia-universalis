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
    Area.includes(:religion_1444, :religion_1618).map do |a|
      {
        id:                  a.id,
        name:                a.name,
        polygon_coordinates: a.polygon_coordinates,
        estimated_provinces: a.estimated_provinces,
        is_electoral_area:   a.is_electoral_area,
        religion_1444:       serialize_religion(a.religion_1444),
        religion_1618:       serialize_religion(a.religion_1618)
      }
    end
  end

  # ── Realms ────────────────────────────────────────
  def serialize_realms
    Realm.includes(:capital_area).map do |r|
      {
        id:               r.id,
        name:             r.name,
        shield_image_url: r.shield_image_url,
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
        province_size:      p.province_size,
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
end
