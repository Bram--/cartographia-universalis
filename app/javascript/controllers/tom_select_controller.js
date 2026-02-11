// app/javascript/controllers/tom_select_controller.js
import { Controller } from "@hotwired/stimulus"
import TomSelect from "tom-select"

export default class extends Controller {
    connect() {
        this.select = new TomSelect(this.element, {
            copyAttributesToOptions: true, // Crucial: This makes data-shield available to the renderers
            render: {
                option: function(data, escape) {
                    const shieldUrl = data.shield; // Retrieved from the data-shield attribute
                    const shield = shieldUrl ?
                        `<img src="${shieldUrl}" class="realm-shield-thumb" style="width:20px; height:20px; object-fit:contain; margin-right:8px;">` :
                        `<div class="realm-shield-placeholder" style="display:inline-block; width:20px; text-align:center; margin-right:8px; opacity:0.3;"><i class="fa-solid fa-shield"></i></div>`;

                    return `<div style="display:flex; align-items:center; padding: 4px 8px;">
                    ${shield}
                    <span style="font-family: var(--font-body); font-size: 0.875rem;">${escape(data.text)}</span>
                  </div>`;
                },
                item: function(data, escape) {
                    const shieldUrl = data.shield;
                    const shield = shieldUrl ?
                        `<img src="${shieldUrl}" class="realm-shield-thumb" style="width:18px; height:18px; object-fit:contain; margin-right:6px;">` :
                        `<span style="margin-right:6px; opacity:0.3;"><i class="fa-solid fa-shield"></i></span>`;

                    return `<div style="display:flex; align-items:center;">
                    ${shield}
                    <span>${escape(data.text)}</span>
                  </div>`;
                }
            }
        });
    }

    disconnect() {
        if (this.select) this.select.destroy();
    }
}