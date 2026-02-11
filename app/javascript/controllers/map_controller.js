// app/javascript/controllers/map_controller.js
import {Controller} from "@hotwired/stimulus"

// If installed via importmap / yarn, uncomment:
// import L from "leaflet"

export default class extends Controller {
    static targets = [
        "container", "search", "results",
        "loading", "loadingText",
        "era1444Btn", "era1618Btn"
    ]

    static values = {
        url: String,
        era: {type: Number, default: 1444},
        image1444: String,
        image1618: String
    }

    // ═══════════════════════════════════════════
    //  LIFECYCLE
    // ═══════════════════════════════════════════

    connect() {
        if (typeof L === "undefined") {
            this.setLoadingText("Error: Leaflet library not loaded. Refresh the page.")
            return
        }

        this.mapData = null
        this.layerGroups = {}
        this.allEntities = []
        this.markerRegistry = new Map()
        this.imageOverlay = null

        this._onDocClick = this._handleDocumentClick.bind(this)
        document.addEventListener("click", this._onDocClick)

        this._initMap()
        this._loadData()
    }

    disconnect() {
        document.removeEventListener("click", this._onDocClick)
        if (this.map) {
            this.map.remove();
            this.map = null
        }
    }

    // ═══════════════════════════════════════════
    //  MAP INITIALISATION
    // ═══════════════════════════════════════════
    // The bounds define [[south-west], [north-east]] in CRS.Simple coords.
    static MAP_WIDTH = 7731
    static MAP_HEIGHT = 4611
    static MAP_BOUNDS = [[-4611, 0], [0, 7731]]

    _initMap() {
        const bounds = this.constructor.MAP_BOUNDS

        this.map = L.map(this.containerTarget, {
            crs: L.CRS.Simple,
            minZoom: -5,
            maxZoom: 5,
            zoomSnap: 0.25,
            zoomDelta: 0.5,
            maxBounds: L.latLngBounds(bounds).pad(0.1),
            maxBoundsViscosity: 0.8,
            attributionControl: false
        })

        // --- Image overlay (starts with 1444) ---
        this._setMapImage(this.image1444Value, bounds)

        this.map.fitBounds(bounds)

        // --- Data layers sit on top of the image ---
        this.layerGroups = {
            seas: L.layerGroup().addTo(this.map),
            areas: L.layerGroup().addTo(this.map),
            realms: L.layerGroup().addTo(this.map),
            tradeNodes: L.layerGroup().addTo(this.map),
            provinces: L.layerGroup().addTo(this.map)
        }
    }

    // ═══════════════════════════════════════════
    //  IMAGE OVERLAY SWAP
    // ═══════════════════════════════════════════

    _setMapImage(url, bounds) {
        bounds = bounds || this.constructor.MAP_BOUNDS

        if (this.imageOverlay) {
            this.map.removeLayer(this.imageOverlay)
        }

        this.imageOverlay = L.imageOverlay(url, bounds, {
            opacity: 1,
            interactive: false,
            zIndex: 0
        }).addTo(this.map)

        // Ensure the image sits behind every data layer
        this.imageOverlay.bringToBack()
    }

    _imageForEra(era) {
        return era === 1618 ? this.image1618Value : this.image1444Value
    }

    // ═══════════════════════════════════════════
    //  DATA LOADING
    // ═══════════════════════════════════════════

    async _loadData() {
        try {
            this.setLoadingText("Loading map data…")

            const res = await fetch(this.urlValue)
            if (!res.ok) throw new Error(`HTTP ${res.status}`)

            this.mapData = await res.json()

            this.setLoadingText("Rendering layers…")
            await new Promise(r => requestAnimationFrame(r))

            this._buildSearchIndex()
            this._renderAllLayers()
            this._addLayerControl()
            this._hideLoading()
        } catch (err) {
            console.error("[map] load failed:", err)
            this.setLoadingText("Failed to load map data. Please refresh.")
        }
    }

    setLoadingText(t) {
        if (this.hasLoadingTextTarget) this.loadingTextTarget.textContent = t
    }

    _hideLoading() {
        if (!this.hasLoadingTarget) return
        this.loadingTarget.classList.add("fade-out")
        setTimeout(() => (this.loadingTarget.style.display = "none"), 800)
    }

// ═══════════════════════════════════════════
//  COORDINATE HELPERS
// ═══════════════════════════════════════════

// Game coords (x right, y down) → Leaflet CRS.Simple (lat = −y, lng = x)
_ll(x, y) {
    return [-y, x]
}

// Normalized [0,1] → pixel coords
    _scalePoint(x, y) {
        return [x * this.constructor.MAP_WIDTH, y * this.constructor.MAP_HEIGHT]
    }

    _polyLL(coords) {
        if (!Array.isArray(coords) || coords.length < 3) return null
        return coords.map(([x, y]) => {
            const [sx, sy] = this._scalePoint(x, y)
            return this._ll(sx, sy)
        })
    }

    _centroid(coords) {
        if (!coords?.length) return null
        const n = coords.length
        const s = coords.reduce(([sx, sy], [x, y]) => [sx + x, sy + y], [0, 0])
        // Average the normalized values FIRST, then scale once
        return this._scalePoint(s[0] / n, s[1] / n)
    }

    // ═══════════════════════════════════════════
    //  RENDER — MASTER
    // ═══════════════════════════════════════════

    _renderAllLayers() {
        this.markerRegistry.clear()
        this._renderSeas()
        this._renderAreas()
        this._renderRealms()
        this._renderTradeNodes()
        this._renderProvinces()
    }

    // ── Seas ─────────────────────────────────

    _renderSeas() {
        const g = this.layerGroups.seas
        g.clearLayers()

        for (const sea of this.mapData.seas) {
            if (sea.x == null || sea.y == null) continue

            const m = L.circleMarker(this._ll(sea.x, sea.y), {
                radius: 9, fillColor: "#3b82f6", color: "#1e3a5f",
                weight: 2, fillOpacity: 0.7
            })
            m.bindPopup(this._popSea(sea))
            m.bindTooltip(sea.name, {direction: "top", className: "map-tip"})
            g.addLayer(m)
            this.markerRegistry.set(`sea_${sea.id}`, m)
        }
    }

    // ── Areas (polygons, coloured by religion) ─

    _renderAreas() {
        const g = this.layerGroups.areas
        const era = this.eraValue
        g.clearLayers()

        for (const area of this.mapData.areas) {
            const ll = this._polyLL(area.polygon_coordinates)
            if (!ll) continue

            const rel = era === 1444 ? area.religion_1444 : area.religion_1618
            const fill = rel?.color || "#6b7280"

            const poly = L.polygon(ll, {
                fillColor: fill,
                fillOpacity: 0.35,
                color: area.is_electoral_area ? "#facc15" : "#4b5563",
                weight: area.is_electoral_area ? 2.5 : 1.5,
                ...(area.is_electoral_area && {dashArray: "6,3"})
            })

            poly.bindPopup(this._popArea(area, era))
            poly.bindTooltip(area.name, {sticky: true, className: "map-tip"})
            g.addLayer(poly)
            this.markerRegistry.set(`area_${area.id}`, poly)
        }
    }

    // ── Realms (shield at capital area centroid) ─

    _renderRealms() {
        const g = this.layerGroups.realms
        g.clearLayers()

        for (const realm of this.mapData.realms) {
            const cap = realm.capital_area
            if (!cap?.polygon_coordinates?.length) continue
            const c = this._centroid(cap.polygon_coordinates)
            if (!c) continue

            const hasShield = !!realm.shield_image_url
            const icon = L.divIcon({
                html: `
          <div class="realm-marker-inner${hasShield ? "" : " no-shield"}">
            ${hasShield
                    ? `<img src="${this._esc(realm.shield_image_url)}" class="realm-shield" alt="${this._esc(realm.name)}" />`
                    : `<span>${this._esc(realm.name[0])}</span>`}
          </div>
          <div class="realm-label">${this._esc(realm.name)}</div>`,
                className: "realm-div-icon",
                iconSize: [48, 60],
                iconAnchor: [24, 30]
            })

            const m = L.marker(this._ll(c[0], c[1]), {icon})
            m.bindPopup(this._popRealm(realm))
            g.addLayer(m)
            this.markerRegistry.set(`realm_${realm.id}`, m)
        }
    }

    // ── Trade Nodes ──────────────────────────

    _renderTradeNodes() {
        const g = this.layerGroups.tradeNodes
        g.clearLayers()

        for (const tn of this.mapData.trade_nodes) {
            if (tn.x == null || tn.y == null) continue

            const m = L.circleMarker(this._ll(tn.x, tn.y), {
                radius: 7,
                fillColor: tn.is_maritime ? "#06b6d4" : "#f59e0b",
                color: tn.is_maritime ? "#164e63" : "#78350f",
                weight: 2,
                fillOpacity: 0.85
            })
            m.bindPopup(this._popTradeNode(tn))
            m.bindTooltip(tn.name, {direction: "top", className: "map-tip"})
            g.addLayer(m)
            this.markerRegistry.set(`trade_node_${tn.id}`, m)
        }
    }

    // ── Provinces ────────────────────────────

    _renderProvinces() {
        const g = this.layerGroups.provinces
        const era = this.eraValue
        g.clearLayers()

        for (const p of this.mapData.provinces) {
            if (p.x == null || p.y == null) continue

            const owner = era === 1444 ? p.owner_1444 : p.owner_1618
            const base = owner ? this._hashColour(owner.name) : "#6b7280"

            const m = L.circleMarker(this._ll(p.x, p.y), {
                radius: p.is_gold_province ? 6 : 4,
                fillColor: p.is_gold_province ? "#eab308" : base,
                color: p.has_port ? "#22d3ee" : "#1f2937",
                weight: p.has_port ? 2 : 1,
                fillOpacity: 0.8
            })
            m.bindPopup(this._popProvince(p, era))
            m.bindTooltip(p.name, {direction: "top"})
            g.addLayer(m)
            this.markerRegistry.set(`province_${p.id}`, m)
        }
    }

    // ═══════════════════════════════════════════
    //  POPUP BUILDERS
    // ═══════════════════════════════════════════

    _popSea(s) {
        return `<div class="mp">
      <h3>🌊 ${this._esc(s.name)}</h3>
      <p><b>Trade Protection:</b> ${s.trade_protection_slots ?? "—"} slots</p>
    </div>`
    }

    _popArea(a, era) {
        const r = era === 1444 ? a.religion_1444 : a.religion_1618
        return `<div class="mp">
      <h3>📍 ${this._esc(a.name)}</h3>
      ${a.is_electoral_area ? '<span class="mp-badge gold">⚜ Electoral</span>' : ""}
      <p><b>Religion (${era}):</b>
        <span style="color:${r?.color || "inherit"}">${r?.name || "Unknown"}</span></p>
      <p><b>Group:</b> ${r?.group || "—"}</p>
      <p><b>Est. Provinces:</b> ${a.estimated_provinces}</p>
    </div>`
    }

    _popRealm(r) {
        return `<div class="mp">
      ${r.shield_image_url ? `<img src="${this._esc(r.shield_image_url)}" class="pp-shield"/>` : ""}
      <h3>👑 ${this._esc(r.name)}</h3>
      <p><b>Capital Area:</b> ${r.capital_area?.name || "None"}</p>
    </div>`
    }

    _popTradeNode(tn) {
        return `<div class="mp">
      <h3>💰 ${this._esc(tn.name)}</h3>
      <p><b>Type:</b> ${tn.is_maritime ? "⚓ Maritime" : "🏔 Inland"}</p>
    </div>`
    }

    _popProvince(p, era) {
        const owner = era === 1444 ? p.owner_1444 : p.owner_1618
        const tags = []
        if (p.has_port) tags.push("⚓ Port")
        if (p.is_gold_province) tags.push("💰 Gold")
        if (p.is_island_province) tags.push("🏝 Island")

        return `<div class="mp">
      <h3>🏘 ${this._esc(p.name)}</h3>
      ${tags.length ? `<div class="mp-tags">${tags.map(t => `<span class="mp-badge">${t}</span>`).join("")}</div>` : ""}
      <p><b>Owner (${era}):</b> ${owner?.name || "Uncolonized"}</p>
      <p><b>Area:</b> ${p.area?.name || "—"}</p>
      <p><b>Size:</b> ${p.province_size}</p>
    </div>`
    }

    // ═══════════════════════════════════════════
    //  ERA TOGGLE
    // ═══════════════════════════════════════════

    setEra({params: {era}}) {
        const next = parseInt(era, 10)
        if (next === this.eraValue) return

        this.eraValue = next
        this.era1444BtnTarget.classList.toggle("active", next === 1444)
        this.era1618BtnTarget.classList.toggle("active", next === 1618)

        // 1) Swap the background map image
        this._setMapImage(this._imageForEra(next))

        // 2) Re-render era-sensitive data layers
        this._renderAreas()
        this._renderProvinces()
    }

    // ═══════════════════════════════════════════
    //  SEARCH
    // ═══════════════════════════════════════════

    _buildSearchIndex() {
        this.allEntities = []
        const add = (type, name, id, x, y) => {
            if (x != null && y != null) this.allEntities.push({
                type,
                name,
                id,
                x,
                y
            })
        }

        for (const s of this.mapData.seas) add("sea", s.name, s.id, s.x, s.y)
        for (const a of this.mapData.areas) {
            const c = this._centroid(a.polygon_coordinates)
            if (c) add("area", a.name, a.id, c[0], c[1])
        }
        for (const r of this.mapData.realms) {
            if (r.capital_area?.polygon_coordinates?.length) {
                const c = this._centroid(r.capital_area.polygon_coordinates)
                if (c) add("realm", r.name, r.id, c[0], c[1])
            }
        }
        for (const tn of this.mapData.trade_nodes) add("trade_node", tn.name, tn.id, tn.x, tn.y)
        for (const p of this.mapData.provinces) add("province", p.name, p.id, p.x, p.y)
    }

    onSearch() {
        if (!this.allEntities.length) return

        const q = this.searchTarget.value.trim().toLowerCase()
        if (q.length < 2) {
            this.resultsTarget.classList.add("hidden");
            return
        }

        const hits = this.allEntities
            .filter(e => e.name.toLowerCase().includes(q))
            .slice(0, 30)

        if (!hits.length) {
            this.resultsTarget.innerHTML = '<div class="sr-empty">No results found</div>'
            this.resultsTarget.classList.remove("hidden")
            return
        }

        const icons = {
            sea: "🌊",
            area: "📍",
            realm: "👑",
            trade_node: "💰",
            province: "🏘"
        }
        const labels = {
            sea: "Seas",
            area: "Areas",
            realm: "Realms",
            trade_node: "Trade Nodes",
            province: "Provinces"
        }
        const grouped = {}
        for (const h of hits) (grouped[h.type] ||= []).push(h)

        let html = ""
        for (const [type, items] of Object.entries(grouped)) {
            html += `<div class="sr-cat">${icons[type]} ${labels[type]}</div>`
            for (const i of items) {
                html += `<button class="sr-item"
                   data-action="click->map#flyToResult"
                   data-x="${i.x}" data-y="${i.y}"
                   data-entity-type="${i.type}"
                   data-entity-id="${i.id}">${this._esc(i.name)}</button>`
            }
        }

        this.resultsTarget.innerHTML = html
        this.resultsTarget.classList.remove("hidden")
    }

    closeSearch() {
        this.resultsTarget.classList.add("hidden")
    }

    _handleDocumentClick(e) {
        if (this.hasResultsTarget && !e.target.closest(".map-search-panel")) {
            this.closeSearch()
        }
    }

    flyToResult(e) {
        const el = e.currentTarget
        const x = parseFloat(el.dataset.x)
        const y = parseFloat(el.dataset.y)
        const type = el.dataset.entityType
        const id = el.dataset.entityId

        const zoom = {sea: -1, area: 0, realm: 0, trade_node: 0, province: 1}
        this.map.flyTo(this._ll(x, y), zoom[type] ?? 0, {duration: 0.6})

        const layer = this.markerRegistry.get(`${type}_${id}`)
        if (layer) setTimeout(() => layer.openPopup(), 700)

        this.closeSearch()
        this.searchTarget.value = ""
    }

    // ═══════════════════════════════════════════
    //  LAYER CONTROL & BOUNDS
    // ═══════════════════════════════════════════

    _addLayerControl() {
        L.control.layers(null, {
            "🌊 Seas": this.layerGroups.seas,
            "📍 Areas": this.layerGroups.areas,
            "👑 Realms": this.layerGroups.realms,
            "💰 Trade Nodes": this.layerGroups.tradeNodes,
            "🏘 Provinces": this.layerGroups.provinces
        }, {position: "bottomright", collapsed: false}).addTo(this.map)
    }

    // ═══════════════════════════════════════════
    //  UTILITIES
    // ═══════════════════════════════════════════

    _hashColour(str) {
        let h = 0
        for (let i = 0; i < str.length; i++) h = str.charCodeAt(i) + ((h << 5) - h)
        return `hsl(${Math.abs(h) % 360}, 60%, 50%)`
    }

    _esc(s) {
        if (!s) return ""
        const el = document.createElement("span")
        el.textContent = s
        return el.innerHTML
    }
}