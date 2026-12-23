require "csv"

namespace :provinces do
  desc "Export all provinces, their areas and realms to a single CSV"
  desc "Usage: rake provinces:export_csv OUTPUT=tmp/provinces.csv"
  task export_csv: :environment do
    output_path = ENV.fetch("OUTPUT", Rails.root.join("tmp", "provinces.csv").to_s)

    headers = %w[
      province_name
      area_name
      area_religion_1444
      area_religion_1618
      area_is_electoral_area
      owner_realm_1444
      owner_realm_1618
      province_size_1444
      province_size_1618
      has_port
      is_gold_province
      is_island_province
    ]

    provinces = Province.includes(
      :owner_realm_1444,
      :owner_realm_1618,
      { area: [ :religion_1444, :religion_1618 ] }
    ).order(:name)

    rows = provinces.map do |province|
      area = province.area

      [
        province.name,
        area.name,
        area.religion_1444&.name,
        area.religion_1618&.name,
        area.is_electoral_area,
        province.owner_realm_1444&.name,
        province.owner_realm_1618&.name,
        province.province_size_1444,
        province.province_size_1618,
        province.has_port,
        province.is_gold_province,
        province.is_island_province
      ]
    end

    FileUtils.mkdir_p(File.dirname(output_path))
    CSV.open(output_path, "w") do |csv|
      csv << headers
      rows.each { |row| csv << row }
    end

    puts "Exported #{rows.count} provinces to #{output_path}"
  end
end
