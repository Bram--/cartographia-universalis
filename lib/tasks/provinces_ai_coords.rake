# frozen_string_literal: true
namespace :provinces do
  desc "Use Gemini to detect AI x/y coordinates for top-t provinces missing them"
  task :detect_ai_coords, [:top, :era, :model] => :environment do |_task, args|
    top = (args[:top] || 10).to_i
    era = args[:era] || "1444"
    model = (args[:model] || "gemini-3-flash-preview")

    RubyLLM.configure do |config|
      config.gemini_api_key = ENV.fetch("GEMINI_API_KEY")
    end

    chat = RubyLLM.chat(model:)

    chat.with_instructions(<<~INSTRUCTION)
      Return bounding boxes as a JSON array with labels.
      Never return masks. Limit to 25 objects.
      Output format: [{"box_2d": [y_min, x_min, y_max, x_max], "label": "description"}]
      Coordinates should be normalized to 0-1000.
      Return ONLY valid JSON, no other text.
    INSTRUCTION

    image_url = Rails.root.join("app", "assets", "images", "#{era}-small.jpg")

    provinces = Province
                .where("(ai_x IS NULL OR ai_y IS NULL) AND (verified_x IS NULL OR verified_y IS NULL)")
                .limit(top)

    if provinces.empty?
      puts "No provinces found missing ai_x/ai_y coordinates."
      next
    end

    puts "Found #{provinces.count} province(s) to process..."
    puts "Loading image..."

    image_base = Magick::Image.read(image_url).first
    width = image_base.columns
    height = image_base.rows
    puts "Image dimensions: #{width}x#{height}"
    puts "-" * 50

    provinces.find_each do |province|
      puts "\nProcessing: #{province.name}"

      prompt = <<~PROMPT
        This is a map of Europe. Find the exact location of the text label "#{province.name}"
        and return the bounding box around just that word. Be precise with the coordinates.
      PROMPT

      attempts = 1
      results = []

      attempts.times do |i|
        print "\rEstimating bounding box #{i + 1}/#{attempts}..."
        $stdout.flush

        response = chat.ask(prompt, with: image_url)
        json_match = response.content.match(/\[.*\]/m)

        if json_match
          boxes = JSON.parse(json_match[0])
          results << boxes.first["box_2d"] if boxes.any?
        end
      end

      puts "\r#{" " * 40}"

      if results.empty?
        puts "WARNING: No bounding boxes found for '#{province.name}', skipping."
        next
      end

      # Average the coordinates across attempts
      avg_box = results.transpose.map { |coords| coords.sum / coords.size }
      puts "Averaged bounding box (#{results.size} samples): #{avg_box.inspect}"

      # Convert normalized coordinates (0-1000) to actual pixels
      y_min = (avg_box[0] / 1000.0 * height).to_i
      x_min = (avg_box[1] / 1000.0 * width).to_i
      y_max = (avg_box[2] / 1000.0 * height).to_i
      x_max = (avg_box[3] / 1000.0 * width).to_i

      # Centre point of the bounding box
      ai_x = ((x_min + x_max) / 2.0).round
      ai_y = ((y_min + y_max) / 2.0).round

      puts "Bounding box for '#{province.name}': (#{x_min}, #{y_min}) to (#{x_max}, #{y_max})"
      puts "Centre point: (#{ai_x}, #{ai_y})"

      # Draw bounding box on a copy of the image
      image = image_base.copy
      draw = Magick::Draw.new
      draw.stroke("yellow")
      draw.stroke_width(3)
      draw.fill("none")
      draw.rectangle(x_min, y_min, x_max, y_max)
      draw.draw(image)

      output_dir = Rails.root.join("tmp", "provinces")
      FileUtils.mkdir_p(output_dir)
      output_path = output_dir.join("#{province.name.parameterize}_bbox.jpg")
      image.write(output_path.to_s)

      puts "Saved marked image to: #{output_path}"

      # Update the province record
      province.update!(ai_x: ai_x, ai_y: ai_y)
      puts "Updated Province##{province.id} (#{province.name}) with ai_x: #{ai_x}, ai_y: #{ai_y}"

      puts "-" * 50
    end

    puts "\nDone! Processed #{provinces.count} province(s)."
  end
end