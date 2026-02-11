namespace :areas do
  desc "Count shields in cropped area images using Gemini and store in estimated_provinces"
  desc "Usage: rake areas:count_shields"
  task count_shields: :environment do
    top = ENV.fetch("TOP", "102").to_i

    image_dir = Rails.root.join("data", "images")

    unless Dir.exist?(image_dir)
      abort "ERROR: Image directory not found: #{image_dir}. Run rake areas:crop_polygons first."
    end

    RubyLLM.configure do |config|
      config.gemini_api_key = ENV.fetch("GEMINI_API_KEY")
    end

    chat = RubyLLM.chat(model: "gemini-3-flash-preview")

    chat.with_instructions(<<~INSTRUCTION)
      You are analyzing map sections from Europa Universalis the board game.
      Your task is to count the number of provinces visible in the image.

      Count the following as provinces: shields (coat of arms icons) that have a silver or golden border - do NOT count smaller shields that appear on top of or slightly behind a larger shield.

      Return ONLY a single integer number representing the total count.
      Do not include any other text, explanation, or formatting.
      If you cannot determine the count or see no provinces, return 0.
    INSTRUCTION

    areas = Area.where("polygon_coordinates IS NOT NULL AND polygon_coordinates != '[]'")
            # .where(estimated_provinces: 0)
            .order(:name)
            .limit(top)

    if areas.empty?
      puts "No areas with polygon coordinates found."
      exit
    end

    puts "Counting shields for #{areas.count} areas..."
    puts "-" * 60

    success_count = 0
    error_count = 0

    areas.find_each do |area|
      safe_name = area.name.parameterize
      image_path = image_dir.join("#{safe_name}.jpg")

      unless File.exist?(image_path)
        puts "⚠️  Skipping '#{area.name}' – image not found: #{image_path}"
        error_count += 1
        next
      end

      begin
        print "🔍 #{area.name}... "
        $stdout.flush

        response = chat.ask("How many provinces are visible in this image?", with: image_path.to_s)
        count = response.content.strip.to_i

        area.update!(estimated_provinces: count)

        puts "#{count} shields"
        success_count += 1
      rescue => e
        puts "❌ Error: #{e.message}"
        error_count += 1
      end
    end

    puts "-" * 60
    puts "Done! #{success_count} updated, #{error_count} errors/skipped."
  end
end
