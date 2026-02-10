// app/javascript/controllers/file_drop_controller.js
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["zone", "input", "preview", "prompt"]

    click() {
        this.inputTarget.click()
    }

    dragover(event) {
        event.preventDefault()
        this.zoneTarget.classList.add("file-drop-zone--active")
    }

    dragleave() {
        this.zoneTarget.classList.remove("file-drop-zone--active")
    }

    drop(event) {
        event.preventDefault()
        this.zoneTarget.classList.remove("file-drop-zone--active")

        const files = event.dataTransfer.files
        if (files.length === 0) return

        const file = files[0]
        if (!this.validType(file)) return

        // Assign file to the hidden input
        const dataTransfer = new DataTransfer()
        dataTransfer.items.add(file)
        this.inputTarget.files = dataTransfer.files

        this.showPreview(file)
    }

    preview() {
        const file = this.inputTarget.files[0]
        if (!file) return
        this.showPreview(file)
    }

    showPreview(file) {
        const reader = new FileReader()
        reader.onload = (e) => {
            this.previewTarget.innerHTML = `<img src="${e.target.result}" class="shield-preview-img" />`
            this.previewTarget.style.display = ""
            this.promptTarget.style.display = "none"
        }
        reader.readAsDataURL(file)
    }

    clear() {
        this.inputTarget.value = ""
        this.previewTarget.innerHTML = ""
        this.previewTarget.style.display = "none"
        this.promptTarget.style.display = ""
    }

    validType(file) {
        const allowed = ["image/png", "image/jpeg", "image/svg+xml", "image/webp"]
        return allowed.includes(file.type)
    }
}