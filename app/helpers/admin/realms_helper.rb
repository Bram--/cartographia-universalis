module Admin::RealmsHelper
  def realm_badge(realm)
    return content_tag(:span, "—", class: "text-muted") unless realm
    shield = if realm.shield_image.attached?
               image_tag(realm_shield_base64(realm, :full), class: "realm-shield", alt: realm.name)
             else
               content_tag(:span, "", class: "realm-shield-placeholder")
             end

    content_tag(:div, class: "realm-badge") do
      shield + content_tag(:span, realm.name, class: "realm-name")
    end
  end

  # app/helpers/admin/realms_helper.rb
  def realm_shield_base64(realm, variant_key = :thumb)
    return nil unless realm&.shield_image&.attached?

    # Identify or generate the variant
    # variant_key can be a symbol (:thumb) or a hash ({ resize_to_limit: [32, 32] })
    variant = realm.shield_image.variant(variant_key).processed

    # .download fetches the binary directly from storage (disk or S3)
    # strict_encode64 prevents adding unnecessary newlines
    encoded_image = Base64.strict_encode64(variant.download)

    "data:#{variant.content_type};base64,#{encoded_image}"
  rescue => e
    # Fallback or log if something goes wrong with processing/downloading
    Rails.logger.error "Base64 encoding failed for Realm #{realm.id}: #{e.message}"
    nil
  end
end
