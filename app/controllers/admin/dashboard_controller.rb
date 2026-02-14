# frozen_string_literal: true

class Admin::DashboardController < Admin::BaseController
  def index
    # Geopolitics
    @expansion_leaderboard = StatisticsService.expansionism_leaderboard.first(10)
    @vanished = StatisticsService.vanished_realms
    @rising_stars = StatisticsService.rising_stars
    @island_ratio = StatisticsService.island_concentration.first(5)

    # Economics
    @global_growth = StatisticsService.total_world_development_growth
    @razed_count = StatisticsService.razed_index
    @gold_leaders = StatisticsService.gold_monopoly_leaderboard.first(5)
    @port_powers = StatisticsService.port_density_leaderboard.first(5)

    # Religion & Infrastructure
    @religion_shifts = StatisticsService.religion_conversion_growth
    @stability = StatisticsService.religious_stability_percentage
    @trade_security = StatisticsService.trade_node_security.first(10)
    @safe_zones = StatisticsService.safe_zones
  end
end
