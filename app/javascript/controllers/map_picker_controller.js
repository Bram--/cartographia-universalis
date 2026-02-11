// app/javascript/controllers/map_picker_controller.js
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = [
        "container", "coordX", "coordY", "coordDisplay", "toggleBtn",
        "polygonData", "polygonStatus", "drawBtn", "undoBtn", "clearBtn",
        "overlayToggleBtn"
    ]

    static values = {
        imageWidth:  { type: Number, default: 7731 },
        imageHeight: { type: Number, default: 4611 },
        aiX:         Number,
        aiY:         Number,
        verifiedX:   Number,
        verifiedY:   Number,
        focusX:      Number, // New: X coordinate to focus on (no marker)
        focusY:      Number, // New: Y coordinate to focus on (no marker)
        mode:        { type: String, default: "point" },
        readonly:    { type: Boolean, default: false },
        maps:        Array,
        activeMap:   { type: Number, default: 0 },
        polygon:     String,
        polygonColor: { type: String, default: "#f59e0b" },
        overlayPolygons: Array,
    }

    connect() {
        this._overlayLayers = L.layerGroup()
        this._parseCoords()
        this._initMap()
        this._addImageOverlay()
        this._setInitialView()

        if (this.modeValue === "point") {
            this._placeExistingMarkers()
            if (!this.readonlyValue) {
                this._bindClickHandler()
            }
        }

        if (this.modeValue === "polygon") {
            this._initPolygonDrawing()
        }

        this._updateToggleLabel()
        this._initOverlayLayers()
    }

    disconnect() {
        if (this.map) {
            this.map.remove()
            this.map = null
        }
    }

    // ---------------------------------------------------------------------------
    // Actions
    // ---------------------------------------------------------------------------

    toggleMap() {
        const maps = this.mapsValue
        if (!maps || maps.length < 2) return

        this.activeMapValue = (this.activeMapValue + 1) % maps.length

        const center = this.map.getCenter()
        const zoom = this.map.getZoom()

        if (this.imageOverlay) {
            this.map.removeLayer(this.imageOverlay)
        }
        this._addImageOverlay()

        this.map.setView(center, zoom)
        this._updateToggleLabel()
    }

    startDrawing() {
        if (this._drawHandler) {
            this._drawHandler.enable()
        }
    }

    undoLastPoint() {
        if (this._drawHandler && this._drawHandler._markers && this._drawHandler._markers.length > 0) {
            this._drawHandler.deleteLastVertex()
        }
    }

    clearPolygon() {
        if (this._drawnItems) {
            this._drawnItems.clearLayers()
        }
        this._polygonPixelCoords = []
        this._updatePolygonField()
        this._updatePolygonStatus()
    }

    toggleOverlays() {
        if (this.map.hasLayer(this._overlayLayers)) {
            this.map.removeLayer(this._overlayLayers)
            this.overlayToggleBtnTarget.classList.remove("active")
            this.overlayToggleBtnTarget.innerHTML = '<i class="fa-solid fa-eye"></i> Show Areas'
        } else {
            this.map.addLayer(this._overlayLayers)
            this.overlayToggleBtnTarget.classList.add("active")
            this.overlayToggleBtnTarget.innerHTML = '<i class="fa-solid fa-eye-slash"></i> Hide Areas'
        }
    }

    // ---------------------------------------------------------------------------
    // Private – Shared
    // ---------------------------------------------------------------------------

    _parseCoords() {
        this._parsedVerifiedX = this._parseAttr("data-map-picker-verified-x-value")
        this._parsedVerifiedY = this._parseAttr("data-map-picker-verified-y-value")
        this._parsedAiX       = this._parseAttr("data-map-picker-ai-x-value")
        this._parsedAiY       = this._parseAttr("data-map-picker-ai-y-value")
    }

    _parseAttr(attr) {
        const el = this.element
        if (!el.hasAttribute(attr)) return null

        const raw = el.getAttribute(attr)
        const cleaned = raw.replace(/^["']+|["']+$/g, "").trim()
        const num = parseInt(cleaned, 10)
        return Number.isFinite(num) ? num : null
    }

    _hasVerifiedCoords() {
        return this._parsedVerifiedX !== null && this._parsedVerifiedY !== null
    }

    _hasAiCoords() {
        return this._parsedAiX !== null && this._parsedAiY !== null
    }

    _resolvedCoords() {
        if (this._hasVerifiedCoords()) return { x: this._parsedVerifiedX, y: this._parsedVerifiedY }
        if (this._hasAiCoords())       return { x: this._parsedAiX, y: this._parsedAiY }
        return null
    }

    _currentMapUrl() {
        const maps = this.mapsValue
        if (maps && maps.length > 0) {
            return maps[this.activeMapValue].url
        }
        return ""
    }

    _updateToggleLabel() {
        if (!this.hasToggleBtnTarget) return
        const maps = this.mapsValue
        if (!maps || maps.length < 2) return

        const nextIndex = (this.activeMapValue + 1) % maps.length
        const nextLabel = maps[nextIndex].label
        this.toggleBtnTarget.innerHTML =
            `<i class="fa-solid fa-layer-group"></i> Switch to ${nextLabel}`
    }

    _initMap() {
        const w = this.imageWidthValue
        const h = this.imageHeightValue

        this.map = L.map(this.containerTarget, {
            crs: L.CRS.Simple,
            minZoom: -3,
            maxZoom: 2,
            zoomSnap: 0.2,
            zoomDelta: 0.5,
            wheelDebounceTime: 80,
            zoomAnimation: false,
            attributionControl: false,
        })

        const southWest = this.map.unproject([0, h], 0)
        const northEast = this.map.unproject([w, 0], 0)
        this.imageBounds = L.latLngBounds(southWest, northEast)
        this.map.setMaxBounds(this.imageBounds.pad(0.1))
    }

    _addImageOverlay() {
        const w = this.imageWidthValue
        const h = this.imageHeightValue

        const southWest = this.map.unproject([0, h], 0)
        const northEast = this.map.unproject([w, 0], 0)
        const bounds = new L.LatLngBounds(southWest, northEast)

        this.imageOverlay = L.imageOverlay(this._currentMapUrl(), bounds).addTo(this.map)
    }


    _setInitialView() {
        // 1. If we are in polygon mode and have a polygon, fit to it
        if (this.modeValue === "polygon") {
            const existing = this._getExistingPolygonPixelCoords()
            if (existing && existing.length > 2) {
                const latLngs = existing.map(([x, y]) => this.map.unproject([x, y], 0))
                this.map.fitBounds(L.latLngBounds(latLngs).pad(0.3))
                return
            }
        }

        // 2. If we have a verified or AI point, center on that and zoom in
        const coords = this._resolvedCoords()
        if (coords) {
            const latLng = this.map.unproject([coords.x, coords.y], 0)
            this.map.setView(latLng, -1)
            return
        }

        // 3. NEW: If we have focus coordinates (e.g. from an Area center), zoom there
        if (this.hasFocusXValue && this.hasFocusYValue) {
            const px = (this.focusXValue / 1000) * this.imageWidthValue
            const py = (this.focusYValue / 1000) * this.imageHeightValue
            const latLng = this.map.unproject([px, py], 0)
            this.map.setView(latLng, -1)
            return
        }

        // 4. Default: Show the whole map
        this.map.fitBounds(this.imageBounds)
    }

    // ---------------------------------------------------------------------------
    // Private – Point Mode
    // ---------------------------------------------------------------------------

    _placeExistingMarkers() {
        if (this._hasAiCoords()) {
            const aiLatLng = this.map.unproject([this._parsedAiX, this._parsedAiY], 0)
            L.marker(aiLatLng, {
                icon: this._icon("grey", "robot"),
                interactive: false,
                opacity: 0.6,
            })
                .addTo(this.map)
                .bindTooltip("AI estimate", { direction: "top", offset: [0, -10] })
        }

        if (this._hasVerifiedCoords()) {
            this.verifiedMarker = this._createVerifiedMarker(
                this._parsedVerifiedX,
                this._parsedVerifiedY
            )
        }
    }

    _bindClickHandler() {
        this.map.on("click", (e) => {
            if (this.modeValue === "point") {
                this._handlePointClick(e)
            }
        })
    }

    _handlePointClick(e) {
        const point = this.map.project(e.latlng, 0)
        const x = Math.round(point.x)
        const y = Math.round(point.y)

        if (x < 0 || y < 0 || x > this.imageWidthValue || y > this.imageHeightValue) return

        if (this.verifiedMarker) {
            this.map.removeLayer(this.verifiedMarker)
        }

        this.verifiedMarker = this._createVerifiedMarker(x, y)

        this._parsedVerifiedX = x
        this._parsedVerifiedY = y

        if (this.hasCoordXTarget) this.coordXTarget.value = x
        if (this.hasCoordYTarget) this.coordYTarget.value = y

        if (this.hasCoordDisplayTarget) {
            this.coordDisplayTarget.textContent = `(${x}, ${y})`
        }
    }

    _createVerifiedMarker(x, y) {
        const latLng = this.map.unproject([x, y], 0)
        return L.marker(latLng, { icon: this._icon("#22c55e", "check") })
            .addTo(this.map)
            .bindTooltip(`Verified (${x}, ${y})`, { direction: "top", offset: [0, -10] })
    }

    // ---------------------------------------------------------------------------
    // Private – Polygon Mode
    // ---------------------------------------------------------------------------

    _initPolygonDrawing() {
        this._drawnItems = L.featureGroup().addTo(this.map)
        this._polygonPixelCoords = []

        // Load existing polygon
        this._loadExistingPolygon()

        if (this.readonlyValue) return

        // Create draw handler (polygon only)
        this._drawHandler = new L.Draw.Polygon(this.map, {
            allowIntersection: false,
            showArea: false,
            shapeOptions: {
                color: this.polygonColorValue,
                fillColor: this.polygonColorValue,
                fillOpacity: 0.25,
                weight: 2,
            },
            guidelineDistance: 10,
        })

        // When polygon is completed
        this.map.on(L.Draw.Event.CREATED, (event) => {
            const layer = event.layer

            // Clear previous polygon
            this._drawnItems.clearLayers()
            this._drawnItems.addLayer(layer)

            // Convert latLngs to pixel coords
            const latLngs = layer.getLatLngs()[0]
            this._polygonPixelCoords = latLngs.map((ll) => {
                const p = this.map.project(ll, 0)
                return [Math.round(p.x), Math.round(p.y)]
            })

            this._updatePolygonField()
            this._updatePolygonStatus()
        })

        this._updatePolygonStatus()
    }

    _loadExistingPolygon() {
        const pixelCoords = this._getExistingPolygonPixelCoords()
        if (!pixelCoords || pixelCoords.length < 3) return

        this._polygonPixelCoords = pixelCoords

        const latLngs = pixelCoords.map(([x, y]) => this.map.unproject([x, y], 0))

        const polygon = L.polygon(latLngs, {
            color: this.polygonColorValue,
            fillColor: this.polygonColorValue,
            fillOpacity: 0.25,
            weight: 2,
        })

        this._drawnItems.addLayer(polygon)
    }

    _getExistingPolygonPixelCoords() {
        if (!this.hasPolygonValue || !this.polygonValue) return null

        let normalized
        try {
            normalized = JSON.parse(this.polygonValue)
        } catch (e) {
            return null
        }

        if (!Array.isArray(normalized) || normalized.length < 3) return null

        const w = this.imageWidthValue
        const h = this.imageHeightValue

        // Convert from normalized (0-1000) to pixel coords
        return normalized.map(([nx, ny]) => [
            Math.round((nx / 1000) * w),
            Math.round((ny / 1000) * h),
        ])
    }

    _pixelToNormalized(pixelCoords) {
        const w = this.imageWidthValue
        const h = this.imageHeightValue

        return pixelCoords.map(([px, py]) => [
            Math.round((px / w) * 1000),
            Math.round((py / h) * 1000),
        ])
    }

    _updatePolygonField() {
        if (!this.hasPolygonDataTarget) return

        if (this._polygonPixelCoords.length >= 3) {
            const normalized = this._pixelToNormalized(this._polygonPixelCoords)
            this.polygonDataTarget.value = JSON.stringify(normalized)
        } else {
            this.polygonDataTarget.value = ""
        }
    }

    _updatePolygonStatus() {
        if (!this.hasPolygonStatusTarget) return

        const count = this._polygonPixelCoords.length
        if (count >= 3) {
            this.polygonStatusTarget.innerHTML =
                `<i class="fa-solid fa-check-circle text-success"></i> Polygon with ${count} points`
        } else {
            this.polygonStatusTarget.textContent = "No polygon drawn"
        }
    }

    _initOverlayLayers() {
        if (!this.hasOverlayPolygonsValue) return

        const w = this.imageWidthValue
        const h = this.imageHeightValue

        this.overlayPolygonsValue.forEach(area => {
            const latLngs = area.points.map(([nx, ny]) => {
                const px = (nx / 1000) * w
                const py = (ny / 1000) * h
                return this.map.unproject([px, py], 0)
            })

            L.polygon(latLngs, {
                color: "#333",
                fillColor: "#666",
                fillOpacity: 0.8,
                weight: 1,
                interactive: true
            }).bindTooltip(area.name).addTo(this._overlayLayers)
        })
    }

    // ---------------------------------------------------------------------------
    // Private – Icons
    // ---------------------------------------------------------------------------

    _icon(color, type = "check") {
        const glyph =
            type === "robot"
                ? '<i class="fa-solid fa-robot" style="font-size:14px"></i>'
                : '<i class="fa-solid fa-map-pin" style="font-size:14px"></i>'

        return L.divIcon({
            className: "map-picker-icon",
            html: `
        <div style="
          background: ${color};
          width: 28px; height: 28px;
          border-radius: 50% 50% 50% 0;
          transform: rotate(-45deg);
          display: flex; align-items: center; justify-content: center;
          border: 2px solid #fff;
          box-shadow: 0 2px 6px rgba(0,0,0,.35);
        ">
          <span style="transform:rotate(45deg); color:#fff; line-height:1;">
            ${glyph}
          </span>
        </div>
      `,
            iconSize: [28, 28],
            iconAnchor: [14, 28],
            tooltipAnchor: [0, -28],
        })
    }
}