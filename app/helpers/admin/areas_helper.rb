module Admin::AreasHelper
  def area_polygon_badge(area)
    if area.polygon_coordinates.present?
      point_count = area.polygon_coordinates.is_a?(String) ? JSON.parse(area.polygon_coordinates).size : area.polygon_coordinates.size

      content_tag :span, class: "badge badge-success", style: "display: inline-flex; align-items: center; gap: 4px; background: #065f46; color: #ecfdf5; padding: 2px 8px; border-radius: 12px; font-size: 0.75rem;" do
        concat content_tag(:i, "", class: "fa-solid fa-draw-polygon")
        concat "#{point_count} pts"
      end
    else
      content_tag :span, "No Map", class: "text-muted", style: "font-size: 0.75rem; border: 1px dashed #444; padding: 2px 8px; border-radius: 12px;"
    end
  rescue
    content_tag :span, "Error", class: "badge badge-danger"
  end
end
