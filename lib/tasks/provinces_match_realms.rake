namespace :provinces do
  desc "Match province shield crops to realms using DINOv2 embeddings"
  desc "Usage: rake provinces:match_realms THRESHOLD=0.85 PROVINCE_NAME=Ajuuraan"
  task match_realms: :environment do
    require "informers"

    threshold = ENV.fetch("THRESHOLD", "0.82").to_f
    province_name = ENV["PROVINCE_NAME"]

    extractor = Informers.pipeline("image-feature-extraction", "Xenova/dinov2-base")

    realms = Realm.where.not(shield_embedding: nil)

    if realms.empty?
      abort "ERROR: No realms with embeddings found."
    end

    realm_embeddings = realms.map do |realm|
      embedding = realm.shield_embedding.unpack("f*")
      {
        realm: realm,
        embedding: normalize(embedding)
      }
    end

    puts "Loaded #{realm_embeddings.count} realm embeddings"
    puts "Threshold: #{(threshold * 100).round(1)}%"

    if province_name
      province = Province.find_by("LOWER(name) = ?", province_name.downcase)

      if province.nil?
        abort "ERROR: Province '#{province_name}' not found."
      end

      puts "\n#{"=" * 60}"
      puts "DEBUG MODE: Processing single province '#{province.name}'"
      puts "=" * 60

      %w[1444 1618].each do |year|
        puts "\n--- Year #{year} ---"

        image_dir = Rails.root.join("data", "images", "provinces", year)

        unless Dir.exist?(image_dir)
          puts "⚠️  Skipping #{year} – image directory not found"
          next
        end

        safe_name = province.name.parameterize
        image_path = image_dir.join("#{safe_name}.jpg")

        unless File.exist?(image_path)
          puts "⚠️  Image not found: #{image_path}"
          next
        end

        puts "Image path: #{image_path}"

        begin
          province_embedding = normalize(extract_embedding(extractor, image_path.to_s))
          puts "Embedding dimensions: #{province_embedding.length}"

          matches = realm_embeddings.map do |re|
            {
              realm: re[:realm],
              similarity: dot_product(province_embedding, re[:embedding])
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
            puts "\n📍 Expected realm '#{name_match[:realm].name}' ranked ##{rank} (#{(name_match[:similarity] * 100).round(2)}%)"
          else
            puts "\n⚠️  No realm found matching province name '#{province.name}'"
          end

          realm_column = "owner_realm_#{year}_id"
          current_realm_id = province.send(realm_column)
          if current_realm_id
            current_realm = Realm.find(current_realm_id)
            puts "Currently assigned to: #{current_realm.name}"
          else
            puts "Currently unassigned"
          end

        rescue => e
          puts "❌ Error: #{e.message}"
          puts e.backtrace.first(5).join("\n")
        end
      end

    else
      %w[1444 1618].each do |year|
        puts "\n#{"=" * 60}"
        puts "Processing year #{year}"
        puts "=" * 60

        image_dir = Rails.root.join("data", "images", "provinces", year)

        unless Dir.exist?(image_dir)
          puts "⚠️  Skipping #{year} – image directory not found"
          next
        end

        realm_column = "owner_realm_#{year}_id"

        provinces = Province.where.not(verified_x: nil, verified_y: nil)
                    .where(realm_column => nil)

        if provinces.empty?
          puts "No unmatched provinces found for #{year}."
          next
        end

        puts "Found #{provinces.count} province(s) to process..."
        puts "-" * 60

        success_count = 0
        skip_count    = 0
        error_count   = 0

        provinces.find_each do |province|
          safe_name = province.name.parameterize
          image_path = image_dir.join("#{safe_name}.jpg")

          unless File.exist?(image_path)
            puts "⚠️  Skipping '#{province.name}' – image not found"
            error_count += 1
            next
          end

          begin
            province_embedding = normalize(extract_embedding(extractor, image_path.to_s))

            matches = realm_embeddings.map do |re|
              {
                realm: re[:realm],
                similarity: dot_product(province_embedding, re[:embedding])
              }
            end.sort_by { |m| -m[:similarity] }

            best = matches.first
            second = matches.second

            name_match = matches.find { |m| m[:realm].name.downcase == province.name.downcase }
            if name_match
              rank = matches.index(name_match) + 1
              puts "📍 #{province.name} name match at rank ##{rank} (#{(name_match[:similarity] * 100).round(1)}%)"
            end

            if best[:similarity] >= threshold
              gap = best[:similarity] - second[:similarity]
              puts "✅ #{province.name} → #{best[:realm].name} (#{(best[:similarity] * 100).round(1)}%, gap: #{(gap * 100).round(1)}%)"
              province.update!(realm_column => best[:realm].id)
              success_count += 1
            else
              puts "⏭️  #{province.name} – best: #{best[:realm].name} (#{(best[:similarity] * 100).round(1)}%) below threshold"
              skip_count += 1
            end

          rescue => e
            puts "❌ #{province.name} – #{e.message}"
            error_count += 1
          end
        end

        puts "-" * 60
        puts "#{year}: #{success_count} matched, #{skip_count} skipped, #{error_count} errors."
      end
    end

    puts "\nDone!"
  end
end

def extract_embedding(extractor, image_path)
  result = extractor.(image_path)
  patches = result[0]
  patches.transpose.map { |dim| dim.sum / dim.size.to_f }
end

def normalize(vec)
  magnitude = Math.sqrt(vec.sum { |x| x * x })
  return vec if magnitude.zero?
  vec.map { |x| x / magnitude }
end

def dot_product(a, b)
  a.zip(b).sum { |x, y| x * y }
end
