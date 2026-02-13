# lib/tasks/provinces_match_realms.rake

require "vips"

namespace :provinces do
  desc "Match province shields using color histogram"
  task match_realms_histogram: :environment do
    province_name = ENV["PROVINCE_NAME"]
    threshold = ENV.fetch("THRESHOLD", "0.85").to_f

    realms = Realm.joins(:shield_image_attachment).where.not(shield_embedding: nil)

    if realms.empty?
      abort "ERROR: No realms with shield images found."
    end

    puts "Computing realm histograms..."
    realm_histograms = realms.map do |realm|
      tempfile = Tempfile.new([ "shield_", ".png" ])
      tempfile.binmode
      tempfile.write(realm.shield_image.download)
      tempfile.close

      {
        realm: realm,
        histogram: compute_color_histogram(tempfile.path)
      }
    ensure
      tempfile&.unlink
    end

    puts "Loaded #{realm_histograms.count} realm histograms"

    if province_name
      province = Province.find_by("LOWER(name) = ?", province_name.downcase)
      abort "ERROR: Province '#{province_name}' not found." unless province

      %w[1444 1618].each do |year|
        puts "\n--- Year #{year} ---"

        image_path = Rails.root.join("data", "images", "provinces", year, "#{province.name.parameterize}.jpg")

        unless File.exist?(image_path)
          puts "⚠️  Image not found: #{image_path}"
          next
        end

        province_hist = compute_color_histogram(image_path.to_s)

        matches = realm_histograms.map do |rh|
          {
            realm: rh[:realm],
            similarity: histogram_similarity(province_hist, rh[:histogram])
          }
        end.sort_by { |m| -m[:similarity] }

        puts "\nTop 20 matches:"
        matches.first(20).each_with_index do |m, i|
          marker = m[:realm].name.downcase == province.name.downcase ? " <<< EXPECTED" : ""
          puts "  #{(i + 1).to_s.rjust(2)}. #{m[:realm].name.ljust(30)} #{(m[:similarity] * 100).round(2)}%#{marker}"
        end

        name_match = matches.find { |m| m[:realm].name.downcase == province.name.downcase }
        if name_match
          rank = matches.index(name_match) + 1
          puts "\n📍 Expected realm '#{name_match[:realm].name}' ranked ##{rank}"
        end
      end
    end

    puts "\nDone!"
  end
end

def compute_color_histogram(image_path, bins: 8)
  image = Vips::Image.new_from_file(image_path)

  # Ensure RGB
  if image.bands == 4
    image = image.flatten(background: [ 255, 255, 255 ])
  elsif image.bands == 1
    image = image.colourspace(:srgb)
  end

  # Resize to consistent size for fair comparison
  image = image.thumbnail_image(64, height: 64, crop: :centre)

  # Get pixel data
  pixels = image.write_to_memory.unpack("C*")

  histogram = Array.new(bins ** 3, 0)
  bin_size = 256 / bins

  pixels.each_slice(3) do |r, g, b|
    next unless r && g && b
    r_bin = [ r / bin_size, bins - 1 ].min
    g_bin = [ g / bin_size, bins - 1 ].min
    b_bin = [ b / bin_size, bins - 1 ].min
    index = r_bin * bins * bins + g_bin * bins + b_bin
    histogram[index] += 1
  end

  # Normalize
  total = histogram.sum.to_f
  histogram.map { |v| v / total }
end

def histogram_similarity(h1, h2)
  # Histogram intersection (higher = more similar)
  h1.zip(h2).sum { |a, b| [ a, b ].min }
end
