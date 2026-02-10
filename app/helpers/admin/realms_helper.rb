module Admin::RealmsHelper
  def realm_badge(realm)
    return content_tag(:span, "—", class: "text-muted") unless realm

    color = "#666"

    shield = if realm.shield_image.attached?
               image_tag(realm.shield_image.variant(resize_to_limit: [48, 48]),
                         class: "realm-shield", alt: realm.name)
             elsif realm.shield_image_url.present?
               image_tag(realm.shield_image_url, class: "realm-shield", alt: realm.name)
             else
               content_tag(:span, "", class: "realm-shield-placeholder", style: "background: #{color}")
             end

    content_tag(:div, class: "realm-badge", style: "--realm-color: #{color}") do
      shield + content_tag(:span, realm.name, class: "realm-name")
    end
  end
end
