namespace :maps do
  desc "Generate a grid overlay map and PDF lookup tables"
  task generate: :environment do
    require "mini_magick"
    require "prawn"

    year = ENV.fetch("YEAR", "1444")
    crop_offset_x = 415
    source_path = Rails.root.join("app", "assets", "images", "#{year}.jpg")
    output_dir = Rails.root.join("data", "maps")
    FileUtils.mkdir_p(output_dir)

    unless File.exist?(source_path)
      abort "ERROR: Source image not found: #{source_path}"
    end

    # =========================================
    # STEP 0: Prepare the cropped base image
    # =========================================
    cropped_path = output_dir.join("#{year}_cropped.jpg")

    image = MiniMagick::Image.open(source_path)
    orig_width = image.width
    orig_height = image.height
    target_width = orig_width - crop_offset_x

    MiniMagick.convert do |cmd|
      cmd << source_path.to_s
      cmd.crop "#{target_width}x#{orig_height}+#{crop_offset_x}+0"
      cmd << "+repage"
      cmd << cropped_path.to_s
    end

    # =========================================
    # STEP 1: Draw Grid
    # =========================================
    grid_image_path = output_dir.join("#{year}_grid.jpg")

    cols = 17
    cell_size = target_width / cols.to_f
    rows = (orig_height / cell_size).ceil

    col_labels = ("A".."Z").to_a.first(cols)
    row_labels = (1..rows).map(&:to_s)
    label_size = 96

    MiniMagick.convert do |cmd|
      cmd << cropped_path.to_s
      cmd.fill "none"
      cmd.stroke "rgba(50,50,50,0.9)"
      cmd.strokewidth 2
      (0..cols).each { |i| x = i * cell_size; cmd.draw "line #{x},0 #{x},#{orig_height}" }
      (0..rows).each { |i| y = i * cell_size; cmd.draw "line 0,#{y} #{target_width},#{y}" }

      cmd.pointsize label_size
      cmd.font "Helvetica-Bold"

      col_labels.each_with_index do |label, i|
        x = (i * cell_size) + (cell_size / 2) - (label_size / 3)
        y = label_size + 10
        cmd.stroke "black"; cmd.strokewidth 8; cmd.draw "text #{x},#{y} '#{label}'"
        cmd.stroke "none"; cmd.fill "white"; cmd.draw "text #{x},#{y} '#{label}'"
      end

      row_labels.each_with_index do |label, i|
        x = 20
        y = (i * cell_size) + (cell_size / 2) + (label_size / 3)
        cmd.stroke "black"; cmd.strokewidth 8; cmd.draw "text #{x},#{y} '#{label}'"
        cmd.stroke "none"; cmd.fill "white"; cmd.draw "text #{x},#{y} '#{label}'"
      end

      cmd.quality 92
      cmd << grid_image_path.to_s
    end

    FileUtils.rm_f(cropped_path)

    # =========================================
    # STEP 2: Logic for Coordinate Matching
    # =========================================
    def calculate_cell(x, y, cell_size, col_labels, row_labels, offset_x)
      return nil if x.nil? || y.nil?
      rel_x = x - offset_x
      return nil if rel_x < 0
      c = (rel_x / cell_size).to_i
      r = (y / cell_size).to_i
      return nil if c >= col_labels.size || r >= row_labels.size
      "#{col_labels[c]}#{row_labels[r]}"
    end

    province_entries = Province.where.not(verified_x: nil, verified_y: nil).order(:name).filter_map do |p|
      cell = calculate_cell(p.verified_x, p.verified_y, cell_size, col_labels, row_labels, crop_offset_x)
      { name: p.name, cell: cell } if cell
    end

    area_entries = Area.where.not(polygon_coordinates: nil).order(:name).filter_map do |a|
      center = a.polygon_center
      next unless center
      cell = calculate_cell(center[0], center[1], cell_size, col_labels, row_labels, crop_offset_x)
      { name: a.name, cell: cell } if cell
    end

    sea_entries = Sea.where.not(verified_x: nil, verified_y: nil).order(:name).filter_map do |s|
      cell = calculate_cell(s.verified_x, s.verified_y, cell_size, col_labels, row_labels, crop_offset_x)
      { name: s.name, cell: cell } if cell
    end

    trade_node_entries = TradeNode.where.not(verified_x: nil, verified_y: nil).order(:name).filter_map do |tn|
      cell = calculate_cell(tn.verified_x, tn.verified_y, cell_size, col_labels, row_labels, crop_offset_x)
      { name: tn.name, cell: cell } if cell
    end

    # =========================================
    # STEP 3: Generate PDF
    # =========================================
    pdf_path = output_dir.join("#{year}_lookup.pdf")
    background_path = Rails.root.join("data", "background.jpg")
    font_path = Rails.root.join("app", "assets", "fonts")

    Prawn::Document.generate(pdf_path, page_layout: :landscape, margin: 0) do |pdf|
      pdf.font_families.update("ArnoPro" => {
        normal: font_path.join("ArnoPro-Regular.ttf").to_s,
        bold: font_path.join("ArnoPro-Bold.ttf").to_s
      })
      pdf.font "ArnoPro"

      # --- Page 1: Map ---
      pdf.image grid_image_path.to_s, fit: [pdf.bounds.width, pdf.bounds.height], position: :center, vposition: :center

      # --- Helper for Lookup Tables ---
      render_table = lambda do |title, entries, extra_key: nil|
        rows_per_page = 46
        row_height = 14
        side_margin = 50
        gutter = 30

        entries.each_slice(rows_per_page * 2).with_index do |slice, p_idx|
          pdf.start_new_page(layout: :portrait, margin: 0)
          page_width = pdf.bounds.width
          page_height = pdf.bounds.height
          available_width = page_width - (side_margin * 2) - gutter
          col_width = available_width / 2.0
          y_start = page_height - 100

          if File.exist?(background_path)
            pdf.image background_path.to_s, at: [0, page_height], width: page_width, height: page_height
          end

          pdf.fill_color "222222"
          display_title = p_idx > 0 ? "#{title} (continued)" : title
          pdf.draw_text display_title, at: [side_margin, page_height - 50], size: 24, style: :bold

          slice.each_slice(rows_per_page).with_index do |col_items, col_idx|
            x_base = side_margin + (col_idx * (col_width + gutter))

            pdf.font "ArnoPro", style: :bold
            pdf.draw_text title, at: [x_base, y_start + 15], size: 9
            pdf.stroke_color "444444"
            pdf.stroke_horizontal_line x_base, x_base + col_width, at: y_start + 10
            pdf.font "ArnoPro", style: :normal

            col_items.each_with_index do |item, i|
              y = y_start - (i * row_height)
              label = extra_key ? "#{item[:name]} (#{item[extra_key]})" : item[:name]
              txt = label.to_s.truncate(38)

              label_w = pdf.width_of(txt, size: 10)
              cell_w = pdf.width_of(item[:cell].to_s, size: 10)
              available_w = col_width - label_w - cell_w - 5

              if available_w > 0
                dots = (available_w / pdf.width_of(".", size: 10)).to_i
                pdf.draw_text "#{txt} #{"." * dots} #{item[:cell]}", at: [x_base, y], size: 10
              else
                pdf.draw_text "#{txt} #{item[:cell]}", at: [x_base, y], size: 10
              end
            end
          end
        end
      end

      render_table.call("Provinces - #{year}", province_entries)
      render_table.call("Areas - #{year}", area_entries)
      render_table.call("Seas - #{year}", sea_entries)
      render_table.call("Trade Nodes - #{year}", trade_node_entries)
    end

    puts "✅ Done! PDF: #{pdf_path}"
  end
end
