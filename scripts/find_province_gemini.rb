#!/usr/bin/env ruby
# frozen_string_literal: true

require 'ruby_llm'
require 'rmagick'
require 'json'

RubyLLM.configure do |config|
  config.gemini_api_key = ENV['GEMINI_API_KEY']
end

chat = RubyLLM.chat(model: 'gemini-3-flash-preview')

chat.with_instructions(<<~INSTRUCTION)
  Return bounding boxes as a JSON array with labels.
  Never return masks. Limit to 25 objects.
  Output format: [{"box_2d": [y_min, x_min, y_max, x_max], "label": "description"}]
  Coordinates should be normalized to 0-1000.
  Return ONLY valid JSON, no other text.
INSTRUCTION

image_url = 'https://audux.org/assets/img/europa/1444.jpg'
provinces = %w[London Breda Kyzyl-Yar]
areas = %w[Netherlands]

(provinces + areas).each do |province|
  puts "Loading image..."
  image = Magick::Image.read(image_url).first
  width = image.columns
  height = image.rows
  puts "Image dimensions: #{width}x#{height}"
  puts "-" * 50

  prompt = <<~PROMPT
    This is a map of Europe. Find the exact location of the text label "#{province}" 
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
      results << boxes.first['box_2d'] if boxes.any?
    end
  end

  puts "\r#{' ' * 40}" # Clear the line

  if results.empty?
    puts "No bounding boxes found"
    exit 1
  end

  # Average the coordinates
  avg_box = results.transpose.map { |coords| coords.sum / coords.size }
  puts "Averaged bounding box (#{results.size} samples): #{avg_box.inspect}"

  # Convert normalized coordinates (0-1000) to actual pixels
  y_min = (avg_box[0] / 1000.0 * height).to_i
  x_min = (avg_box[1] / 1000.0 * width).to_i
  y_max = (avg_box[2] / 1000.0 * height).to_i
  x_max = (avg_box[3] / 1000.0 * width).to_i

  puts "Bounding box for '#{province}': (#{x_min}, #{y_min}) to (#{x_max}, #{y_max})"

  # Draw bounding box
  draw = Magick::Draw.new
  draw.stroke('yellow')
  draw.stroke_width(3)
  draw.fill('none')
  draw.rectangle(x_min, y_min, x_max, y_max)
  draw.draw(image)

  output_path = "scripts/provinces/#{province.downcase}_bbox.jpg"
  image.write(output_path)

  puts "-" * 50
  puts "Saved marked image to: #{output_path}"
end