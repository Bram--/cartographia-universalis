module Admin::ReligionsHelper
  def religion_icon_base64(religion, variant_key = :thumb)
    return nil unless religion&.icon_image&.attached?

    # Using the variant defined in your Religion model
    variant = religion.icon_image.variant(variant_key).processed
    encoded_image = Base64.strict_encode64(variant.download)

    "data:#{variant.content_type};base64,#{encoded_image}"
  rescue => e
    Rails.logger.error "Base64 encoding failed for Religion #{religion.id}: #{e.message}"
    nil
  end
end
