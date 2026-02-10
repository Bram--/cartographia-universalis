# lib/tasks/crop_areas.rake

namespace :areas do
  desc "Crop polygon regions from source maps for all Areas and save as individual images"
  desc "Usage: rake areas:crop_polygons YEAR=1444 or YEAR=1618"
  task crop_polygons: :environment do
    require "mini_magick"
    require "tempfile"

    year = ENV.fetch("YEAR") { abort "ERROR: Please provide YEAR=1444 or YEAR=1618" }

    unless %w[1444 1618].include?(year)
      abort "ERROR: YEAR must be 1444 or 1618"
    end

    source_path = Rails.root.join("app", "assets", "images", "#{year}.jpg").to_s

    unless File.exist?(source_path)
      abort "ERROR: Source image not found: #{source_path}"
    end

    output_dir = Rails.root.join("data", "images", year)
    FileUtils.mkdir_p(output_dir)

    source_image = MiniMagick::Image.open(source_path)
    img_width  = source_image.width
    img_height = source_image.height

    puts "Source image: #{source_path} (#{img_width}x#{img_height})"
    puts "Output directory: #{output_dir}"
    puts "-" * 60

    areas = Area.where.not(polygon_coordinates: nil)
            .where.not(polygon_coordinates: [])

    if areas.empty?
      puts "No areas with polygon coordinates found."
      exit
    end

    success_count = 0
    error_count   = 0

    areas.find_each do |area|
      polygon = area.polygon_coordinates

      unless polygon.is_a?(Array) && polygon.length >= 3 &&
        polygon.all? { |pt| pt.is_a?(Array) && pt.length == 2 }
        puts "⚠️  Skipping '#{area.name}' – invalid polygon data"
        error_count += 1
        next
      end

      safe_name = area.name.parameterize
      dest_path = output_dir.join("#{safe_name}.jpg").to_s

      begin
        crop_polygon_from_image!(
          source_path: source_path,
          dest_path:   dest_path,
          polygon:     polygon,
          img_width:   img_width,
          img_height:  img_height
        )

        success_count += 1
        puts "✅  #{area.name} → #{dest_path}"
      rescue => e
        error_count += 1
        puts "❌  #{area.name} – #{e.message}"
      end
    end

    puts "-" * 60
    puts "Done! #{success_count} cropped, #{error_count} errors/skipped."
  end
end

def crop_polygon_from_image!(source_path:, dest_path:, polygon:, img_width:, img_height:)
  # Convert normalised (0–1000) → pixel coordinates
  pixel_polygon = polygon.map do |nx, ny|
    [
      (nx.to_f / 1000.0 * img_width).round,
      (ny.to_f / 1000.0 * img_height).round
    ]
  end

  # Ensure polygon is closed
  if pixel_polygon.first != pixel_polygon.last
    pixel_polygon << pixel_polygon.first
  end

  # Bounding box with padding
  xs = pixel_polygon.map(&:first)
  ys = pixel_polygon.map(&:last)

  padding = 10
  min_x       = [xs.min - padding, 0].max
  max_x       = [xs.max + padding, img_width].min
  min_y       = [ys.min - padding, 0].max
  max_y       = [ys.max + padding, img_height].min
  bbox_width  = max_x - min_x
  bbox_height = max_y - min_y

  raise "Invalid bounding box: #{bbox_width}x#{bbox_height}" if bbox_width <= 0 || bbox_height <= 0

  # Translate polygon points to local crop coordinates
  local_points = pixel_polygon.map { |x, y| "#{x - min_x},#{y - min_y}" }.join(" ")

  crop_file  = Tempfile.new(["crop_", ".jpg"])
  mask_file  = Tempfile.new(["mask_", ".png"])
  alpha_file = Tempfile.new(["alpha_", ".png"])

  begin
    # Step 1: Crop bounding box from source
    MiniMagick.convert do |c|
      c << source_path
      c << "-crop" << "#{bbox_width}x#{bbox_height}+#{min_x}+#{min_y}"
      c << "+repage"
      c << crop_file.path
    end

    # Step 2: Create mask at crop size (white = keep, black = discard)
    MiniMagick.convert do |c|
      c << "-size" << "#{bbox_width}x#{bbox_height}"
      c << "xc:black"
      c << "-fill" << "white"
      c << "-draw" << "polygon #{local_points}"
      c << mask_file.path
    end

    # Step 3: Apply mask as alpha channel to cropped image
    MiniMagick.convert do |c|
      c << crop_file.path
      c << mask_file.path
      c << "-alpha" << "Off"
      c << "-compose" << "CopyOpacity"
      c << "-composite"
      c << alpha_file.path
    end

    # Step 4: Flatten transparent regions to white, save as JPG
    MiniMagick.convert do |c|
      c << "-background" << "white"
      c << alpha_file.path
      c << "-flatten"
      c << "-quality" << "95"
      c << dest_path
    end
  ensure
    crop_file.close!
    mask_file.close!
    alpha_file.close!
  end
end