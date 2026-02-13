// app/javascript/controllers/size_toggle_controller.js
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["input", "button"]

    connect() {
        this.setActiveFromValue()
    }

    select(event) {
        const button = event.currentTarget
        const value = button.dataset.value

        // Update hidden input
        this.inputTarget.value = value

        // Update active states
        this.buttonTargets.forEach(btn => btn.classList.remove("active"))
        button.classList.add("active")
    }

    setActiveFromValue() {
        const currentValue = this.inputTarget.value

        this.buttonTargets.forEach(btn => {
            btn.classList.toggle("active", btn.dataset.value === currentValue)
        })

        // Default to first button if nothing selected
        if (!this.element.querySelector(".size-btn.active")) {
            this.buttonTargets[0]?.classList.add("active")
        }
    }
}