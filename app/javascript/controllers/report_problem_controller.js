import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["modal", "form"]

    open(e) {
        e.preventDefault()
        this.modalTarget.classList.remove("hidden")
        this.modalTarget.classList.add("flex")
    }

    close(e) {
        if (e) e.preventDefault()
        this.modalTarget.classList.add("hidden")
        this.modalTarget.classList.remove("flex")
    }

    success(event) {
        if (event.detail.success) {
            this.close()
            this.formTarget.reset()
        }
    }
}
