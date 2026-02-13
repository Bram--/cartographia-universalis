module Admin::ProvincesHelper
  def render_realm_owner(realm, size_value, image_size: :thumb)
    is_active_province = size_value.present?

    if realm.present? && is_active_province
      tag.div(class: "flex items-center gap-2 owner-badge") do
        realm_badge(realm)
      end
    else
      # Big Red X for either No Owner or Size: None
      tag.span("✕",
               class: "unowned-cross text-red-600",
               title: realm.blank? ? "Unowned" : "No Population",
               style: "font-size: 1.4rem; font-weight: 800; line-height: 1;")
    end
  end
end
