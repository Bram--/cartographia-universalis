# frozen_string_literal: true
class StatisticsService
  class << self
    # 1. EXPANSION AND GEOPOLITICS

    def expansionism_leaderboard
      sql = <<-SQL
        WITH counts_1444 AS (
          SELECT owner_realm_1444_id as realm_id, COUNT(*) as start_count 
          FROM provinces GROUP BY 1
        ),
        counts_1618 AS (
          SELECT owner_realm_1618_id as realm_id, COUNT(*) as end_count 
          FROM provinces GROUP BY 1
        )
        SELECT r.name, 
               (COALESCE(c1618.end_count, 0) - COALESCE(c1444.start_count, 0)) as net_growth
        FROM realms r
        LEFT JOIN counts_1444 c1444 ON r.id = c1444.realm_id
        LEFT JOIN counts_1618 c1618 ON r.id = c1618.realm_id
        ORDER BY net_growth DESC;
      SQL
      ActiveRecord::Base.connection.select_all(sql).to_a
    end

    def vanished_realms
      # Real names of realms that had land in 1444 but none in 1618
      Realm.where(id: Province.select(:owner_realm_1444_id))
      .where.not(id: Province.where.not(owner_realm_1618_id: nil).select(:owner_realm_1618_id))
      .pluck(:name)
    end

    def rising_stars
      # Real names of realms that had no land in 1444 but have land in 1618
      Realm.where.not(id: Province.where.not(owner_realm_1444_id: nil).select(:owner_realm_1444_id))
      .where(id: Province.select(:owner_realm_1618_id))
      .pluck(:name)
    end

    def island_concentration
      sql = <<-SQL
        SELECT r.name, 
               ROUND(AVG(is_island_province::int) * 100, 2) as island_ratio
        FROM provinces p
        JOIN realms r ON p.owner_realm_1618_id = r.id
        GROUP BY r.name
        ORDER BY island_ratio DESC;
      SQL
      ActiveRecord::Base.connection.select_all(sql).to_a
    end

    # 2. ECONOMIC AND DEVELOPMENT STATS

    def total_world_development_growth
      # Note: Since these are enums in the model but integers in DB,
      # we sum the raw column values.
      Province.sum("province_size_1618 - province_size_1444")
    end

    def razed_index
      # Counts of provinces where development shrunk
      Province.where("province_size_1618 < province_size_1444").count
    end

    def gold_monopoly_leaderboard
      Province.joins(:owner_realm_1618)
      .where(is_gold_province: true)
      .group("realms.name")
      .order("count_all DESC")
      .count
    end

    def port_density_leaderboard
      sql = <<-SQL
        SELECT r.name, 
               (COUNT(*) FILTER (WHERE has_port = true) * 1.0 / COUNT(*)) as port_ratio
        FROM provinces p
        JOIN realms r ON p.owner_realm_1618_id = r.id
        GROUP BY r.name
        HAVING COUNT(*) > 5
        ORDER BY port_ratio DESC;
      SQL
      ActiveRecord::Base.connection.select_all(sql).to_a
    end

    # 3. RELIGIOUS SHIFTS

    def religion_conversion_growth
      sql = <<-SQL
        WITH rel_1444 AS (SELECT religion_1444_id as id, COUNT(*) as count FROM areas GROUP BY 1),
             rel_1618 AS (SELECT religion_1618_id as id, COUNT(*) as count FROM areas GROUP BY 1)
        SELECT rel.name, 
               (COALESCE(r1618.count, 0) - COALESCE(r1444.count, 0)) as areas_gained
        FROM religions rel
        LEFT JOIN rel_1444 r1444 ON rel.id = r1444.id
        LEFT JOIN rel_1618 r1618 ON rel.id = r1618.id
        ORDER BY areas_gained DESC;
      SQL
      ActiveRecord::Base.connection.select_all(sql).to_a
    end

    def religious_stability_percentage
      total = Area.count
      return 0 if total.zero?

      stable = Area.where("religion_1444_id = religion_1618_id").count
      (stable.to_f / total * 100).round(2)
    end

    # 4. TRADE AND INFRASTRUCTURE

    def trade_node_security
      sql = <<-SQL
        SELECT t.name as trade_node, s.name as protected_by_sea, s.trade_protection_slots
        FROM trade_nodes t
        JOIN seas s ON t.verified_x = s.verified_x AND t.verified_y = s.verified_y
        ORDER BY s.trade_protection_slots DESC;
      SQL
      ActiveRecord::Base.connection.select_all(sql).to_a
    end

    def coastal_development_advantage
      Province.group(:has_port).average(:province_size_1618)
    end

    def safe_zones
      # Areas with no Gold and no Ports
      unsafe_area_ids = Province.where("is_gold_province = ? OR has_port = ?", true, true)
                        .select(:area_id)
                        .distinct

      Area.where.not(id: unsafe_area_ids).pluck(:name)
    end
  end
end