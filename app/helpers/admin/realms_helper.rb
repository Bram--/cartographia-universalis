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

  def realm_shield_base64(realm, variant_key = :thumb)
    return nil unless realm&.shield_image&.attached?

    variant = realm.shield_image.variant(variant_key).processed
    encoded_image = Base64.strict_encode64(variant.download)

    "data:#{variant.content_type};base64,#{encoded_image}"
  rescue => e
    Rails.logger.error "Base64 encoding failed for Realm #{realm.id}: #{e.message}"
    nil
  end
end
