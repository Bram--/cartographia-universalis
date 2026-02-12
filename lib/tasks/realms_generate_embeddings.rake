# lib/tasks/realms.rake

namespace :realms do
  desc "Generate embeddings for realm shield images"
  task generate_embeddings: :environment do
    require "informers"
    require "vips"

    extractor = Informers.pipeline("image-feature-extraction", "Xenova/dinov2-base")

    realms = Realm.where(shield_embedding: nil)

    if realms.empty?
      puts "No realms found needing embeddings."
      exit
    end

    puts "Generating embeddings for #{realms.count} realm(s)..."
    puts "-" * 60

    success_count = 0
    error_count   = 0

    realms.find_each do |realm|
      print "🔍 #{realm.name}... "
      $stdout.flush

      unless realm.shield_image.attached?
        puts "⚠️  No shield_image attached"
        error_count += 1
        next
      end

      begin
        tempfile = Tempfile.new(["shield_", ".png"])
        tempfile.binmode
        tempfile.write(realm.shield_image.download)
        tempfile.close

        # Convert to RGB using vips
        image = Vips::Image.new_from_file(tempfile.path)

        # Ensure 3 channels (RGB)
        if image.bands == 4
          # Remove alpha channel
          image = image.flatten(background: [255, 255, 255])
        elsif image.bands == 1
          # Convert grayscale to RGB
          image = image.colourspace(:srgb)
        end

        rgb_tempfile = Tempfile.new(["shield_rgb_", ".png"])
        image.write_to_file(rgb_tempfile.path)

        result = extractor.(rgb_tempfile.path)
        patches = result[0]  # [num_patches, hidden_dim]
        embedding = patches.transpose.map { |dim| dim.sum / dim.size.to_f }
        # embedding = extractor.(rgb_tempfile.path).flatten

        realm.update!(shield_embedding: embedding.pack("f*"))

        puts "✅ (#{embedding.length} dims)"
        success_count += 1
      rescue => e
        puts "❌ #{e.message}"
        error_count += 1
      ensure
        tempfile&.unlink
        rgb_tempfile&.unlink
      end
    end

    puts "-" * 60
    puts "Done! #{success_count} updated, #{error_count} errors."
  end
end