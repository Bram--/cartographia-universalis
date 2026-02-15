namespace :provinces do
  desc "Crop shield images around verified coordinates for provinces"
  desc "Usage: rake provinces:crop_shields"
  task crop_shields: :environment do
    require "mini_magick"

    output_dir_1444 = Rails.root.join("data", "images", "provinces", "1444")
    output_dir_1618 = Rails.root.join("data", "images", "provinces", "1618")
    FileUtils.mkdir_p(output_dir_1444)
    FileUtils.mkdir_p(output_dir_1618)

    source_1444 = Rails.root.join("app", "assets", "images", "1444.jpg").to_s
    source_1618 = Rails.root.join("app", "assets", "images", "1618.jpg").to_s

    unless File.exist?(source_1444) && File.exist?(source_1618)
      abort "ERROR: Source images not found"
    end

    image_1444 = MiniMagick::Image.open(source_1444)
    image_1618 = MiniMagick::Image.open(source_1618)

    provinces = Province.where.not(verified_x: nil, verified_y: nil)

    if provinces.empty?
      puts "No provinces with verified coordinates found."
      exit
    end

    puts "Processing #{provinces.count} province(s)..."
    puts "-" * 60

    success_count = 0
    error_count = 0

    provinces.find_each do |province|
      safe_name = province.name.parameterize

      begin
        # Crop from 1444 map
        if province.size_1444_small?
          crop_width_1444 = 60
          crop_height_1444 = 80
        else
          crop_width_1444 = 90
          crop_height_1444 = 100
        end

        unless province.size_1444_none? or File.exist?(output_dir_1444.join("#{safe_name}.jpg").to_s)
          x_1444 = province.verified_x - (crop_width_1444 / 2)
          y_1444 = province.verified_y - crop_height_1444

          crop_image(
            source_path: source_1444,
            dest_path: output_dir_1444.join("#{safe_name}.jpg").to_s,
            x: x_1444, y: y_1444,
            width: crop_width_1444, height: crop_height_1444,
            img_width: image_1444.width, img_height: image_1444.height
          )
        end

        # Crop from 1618 map
        if province.size_1618_small?
          crop_width_1618 = 70
          crop_height_1618 = 90
        else
          crop_width_1618 = 90
          crop_height_1618 = 100
        end

        unless province.size_1444_none? or File.exist?(output_dir_1618.join("#{safe_name}.jpg").to_s)
          x_1618 = province.verified_x - (crop_width_1618 / 2)
          y_1618 = province.verified_y - crop_height_1618

          crop_image(
            source_path: source_1618,
            dest_path: output_dir_1618.join("#{safe_name}.jpg").to_s,
            x: x_1618, y: y_1618,
            width: crop_width_1618, height: crop_height_1618,
            img_width: image_1618.width, img_height: image_1618.height
          )
        end
        puts "✅ #{province.name} (1444: #{crop_width_1444}x#{crop_height_1444}, 1618: #{crop_width_1618}x#{crop_height_1618})"

        success_count += 1
      rescue => e
        puts "❌ #{province.name} – #{e.message}"
        error_count += 1
      end
    end

    puts "-" * 60
    puts "Done! #{success_count} processed, #{error_count} errors."
  end

  private

  def crop_image(source_path:, dest_path:, x:, y:, width:, height:, img_width:, img_height:)
    x = [ [ x, 0 ].max, img_width - width ].min
    y = [ [ y, 0 ].max, img_height - height ].min

    MiniMagick.convert do |c|
      c << source_path
      c << "-crop" << "#{width}x#{height}+#{x}+#{y}"
      c << "+repage"
      c << "-quality" << "95"
      c << dest_path
    end
  end
end
