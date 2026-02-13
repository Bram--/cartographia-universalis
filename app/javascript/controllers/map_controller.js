// app/javascript/controllers/map_controller.js
import {Controller} from "@hotwired/stimulus"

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
        image1618: String,
        imageWidth: {type: Number, default: 7731},
        imageHeight: {type: Number, default: 4611},
    }

    static POLY_SCALE = 1000

    // ═══════════════════════════════════════════
    //  LIFECYCLE
    // ═══════════════════════════════════════════
    async connect() {
        if (typeof L === "undefined") {
            this.setLoadingText("Error: Leaflet library not loaded. Refresh the page.")
            return
        }

        this._pinnedLayer = null
        this.allEntities = []
        this.layerGroups = {}
        this.mapData = null
        this.markerRegistry = new Map()

        this._onDocClick = this._handleDocumentClick.bind(this)
        document.addEventListener("click", this._onDocClick)

        this._initMap()
        await this._loadData()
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
    _initMap() {
        const w = this.imageWidthValue
        const h = this.imageHeightValue

        this.map = L.map(this.containerTarget, {
            crs: L.CRS.Simple,
            minZoom: -2.15,
            maxZoom: 2,
            zoomSnap: 0.25,
            zoomDelta: 0.5,
            zoomAnimation: false,
            attributionControl: false,
            zoomControl: false
        })

        L.control.zoom({position: 'bottomleft'}).addTo(this.map)

        const southWest = this.map.unproject([0, h], 0)
        const northEast = this.map.unproject([w, 0], 0)
        this.imageBounds = L.latLngBounds(southWest, northEast)
        this.map.setMaxBounds(this.imageBounds.pad(0.1))
        this.map.on('click', () => this._unpinAll())

        // Create BOTH overlays up front so the browser fetches both images
        // into living <img> DOM nodes — no GC, no cache-header concerns.
        const overlayOpts = {interactive: false, zIndex: 0}

        this._overlays = {}
        if (this.image1444Value) {
            this._overlays[1444] = L.imageOverlay(
                this.image1444Value, this.imageBounds,
                {...overlayOpts, opacity: this.eraValue === 1444 ? 1 : 0}
            ).addTo(this.map)
        }
        if (this.image1618Value) {
            this._overlays[1618] = L.imageOverlay(
                this.image1618Value, this.imageBounds,
                {...overlayOpts, opacity: this.eraValue === 1618 ? 1 : 0}
            ).addTo(this.map)
        }

        this.map.fitBounds(this.imageBounds)

        // Data layers on top
        this.layerGroups = {
            seas: L.layerGroup().addTo(this.map),
            areas: L.layerGroup().addTo(this.map),
            tradeNodes: L.layerGroup().addTo(this.map),
            provinces: L.layerGroup().addTo(this.map)
        }
    }

    // ═══════════════════════════════════════════
    //  IMAGE OVERLAY SWAP
    // ═══════════════════════════════════════════
    _setMapImage(era) {
        for (const [key, overlay] of Object.entries(this._overlays)) {
            overlay.setOpacity(parseInt(key, 10) === era ? 1 : 0)
        }
    }

    // ═══════════════════════════════════════════
    //  DATA LOADING
    // ═══════════════════════════════════════════
    async _loadData() {
        try {
            this.setLoadingText("Loading map data…")

            const res = await fetch(this.urlValue)
            if (!res.ok) throw new Error(`HTTP ${res.status}`)

            this.setLoadingText("Processing data…")
            this.mapData = await res.json()

            this.setLoadingText("Rendering layers…")
            await new Promise(r => requestAnimationFrame(r))

            this._buildShieldLookup()
            this._buildSearchIndex()
            this._renderAllLayers()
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

    _buildShieldLookup() {
        this.realmShields = {}
        this.realmNames = {}

        for (const r of this.mapData.realms) {
            this.realmNames[r.id] = r.name
            if (r.shield_base64) {
                this.realmShields[r.id] = r.shield_base64
            }
        }
    }

    // ═══════════════════════════════════════════
    //  COORDINATE HELPERS
    //  Uses map.unproject / project — same as admin controller
    // ═══════════════════════════════════════════

    _pixelToLatLng(x, y) {
        return this.map.unproject([x, y], 0)
    }

    _normalizedToPixel(nx, ny) {
        return [
            (nx / this.constructor.POLY_SCALE) * this.imageWidthValue,
            (ny / this.constructor.POLY_SCALE) * this.imageHeightValue
        ]
    }

    _polyToLatLngs(coords) {
        if (!Array.isArray(coords) || coords.length < 3) return null

        return coords.map(([nx, ny]) => {
            const [px, py] = this._normalizedToPixel(nx, ny)
            return this._pixelToLatLng(px, py)
        })
    }

    _polyCentroid(coords) {
        if (!coords?.length) return null

        const n = coords.length
        let xSum = 0, ySum = 0
        for (const [nx, ny] of coords) {
            xSum += nx
            ySum += ny
        }

        const [px, py] = this._normalizedToPixel(xSum / n, ySum / n)
        return this._pixelToLatLng(px, py)
    }

    // ═══════════════════════════════════════════
    //  RENDER — MASTER
    // ═══════════════════════════════════════════

    _renderAllLayers() {
        this.markerRegistry.clear()
        this._renderSeas()
        this._renderAreas()
        this._renderTradeNodes()
        this._renderProvinces()
    }

    _renderSeas() {
        const g = this.layerGroups.seas
        g.clearLayers()

        for (const sea of this.mapData.seas) {
            if (sea.x == null || sea.y == null) continue

            const ll = this._pixelToLatLng(sea.x, sea.y)

            // Invisible hit-area with a larger radius for easier discovery
            const m = L.circle(ll, {
                radius: 200,
                stroke: false,
                fillOpacity: 0,
                interactive: true
            })

            m.bindTooltip(this._popSea(sea), {
                direction: "top",
                className: "card-tip",
                opacity: 1,
                sticky: false,
                offset: [0, -4]
            })

            m.on('click', (e) => {
                L.DomEvent.stopPropagation(e)
                this._togglePin(m)
            })

            g.addLayer(m)
            this.markerRegistry.set(`sea_${sea.id}`, m)
        }
    }

    _popSea(s) {
        return `<div class="card-wrap">
    <div class="card-icon sea-icon">🌊</div>
    <div class="card-info">
      <div class="card-name">${this._esc(s.name)}</div>
      <div class="card-sub">Trade Protection: ${s.trade_protection_slots ?? "—"} slots</div>
    </div>
  </div>`
    }

    _renderAreas() {
        const g = this.layerGroups.areas
        const era = this.eraValue
        g.clearLayers()

        for (const area of this.mapData.areas) {
            const latLngs = this._polyToLatLngs(area.polygon_coordinates)
            if (!latLngs) continue

            // Create the polygon as an invisible "hit area"
            const poly = L.polygon(latLngs, {
                stroke: false,      // Removes the border (even for electoral areas)
                fillOpacity: 0,     // Makes the interior invisible
                interactive: true   // Keeps tooltips and clicks working
            })

            poly.bindTooltip(this._popArea(area, era), {
                direction: "top",
                className: "card-tip",
                opacity: 1,
                sticky: false,
                offset: [0, -4]
            })

            poly.on('click', (e) => {
                L.DomEvent.stopPropagation(e)
                this._togglePin(poly)
            })

            g.addLayer(poly)
            this.markerRegistry.set(`area_${area.id}`, poly)
        }
    }

    _popArea(a, era) {
        const r = era === 1444 ? a.religion_1444 : a.religion_1618
        const dot = r?.color ? `<span class="area-dot" style="background:${r.color}"></span>` : ""

        return `<div class="area-wrap">
    <div class="area-header">
      <div class="card-name">${this._esc(a.name)}</div>
      ${a.is_electoral_area ? '<span class="area-badge">⚜ Electoral</span>' : ""}
    </div>
    <div class="area-rows">
      <div class="area-row">${dot}<span>${this._esc(r?.name || "Unknown")}</span><span class="card-muted">${this._esc(r?.group || "—")}</span></div>
      <div class="area-row"><span class="card-muted">Est. Provinces:</span><span>${a.estimated_provinces}</span></div>
    </div>
  </div>`
    }

    _renderTradeNodes() {
        const g = this.layerGroups.tradeNodes
        g.clearLayers()

        for (const tn of this.mapData.trade_nodes) {
            if (tn.x == null || tn.y == null) continue

            const ll = this._pixelToLatLng(tn.x, tn.y)

            // We keep the circle for interaction, but make it invisible
            const m = L.circle(ll, {
                radius: 60,      // Keep the radius so there's a "hit area" to hover/click
                stroke: false,   // Remove the border
                fillOpacity: 0,  // Make the fill invisible
                interactive: true
            })

            m.bindTooltip(this._popTradeNode(tn), {
                direction: "top",
                className: "card-tip",
                opacity: 1,
                sticky: false,
                offset: [0, -4]
            })

            m.on('click', (e) => {
                L.DomEvent.stopPropagation(e)
                this._togglePin(m)
            })

            g.addLayer(m)
            this.markerRegistry.set(`trade_node_${tn.id}`, m)
        }
    }

    _popTradeNode(tn) {
        const icon = tn.is_maritime ? "⚓" : "🏔"
        const type = tn.is_maritime ? "Maritime" : "Inland"

        return `<div class="card-wrap">
    <div class="card-icon tn-icon ${tn.is_maritime ? "maritime" : "inland"}">${icon}</div>
    <div class="card-info">
      <div class="card-name">${this._esc(tn.name)}</div>
      <div class="card-sub">${type} Trade Node</div>
    </div>
  </div>`
    }

    _renderProvinces() {
        const g = this.layerGroups.provinces
        if (!g) return

        // 1. Clear existing visual layers
        g.clearLayers()

        // 2. Use the live eraValue
        const era = this.eraValue

        for (const p of this.mapData.provinces) {
            if (p.x == null || p.y == null) continue

            // 3. Explicit owner selection based on current era
            const owner = (era === 1618) ? p.owner_1618 : p.owner_1444

            const base = owner ? this._hashColour(owner.name) : "#6b7280"
            const fill = p.is_gold_province ? "#eab308" : base
            const border = p.has_port ? "#22d3ee" : "rgba(0,0,0,0.25)"


            // 1. Determine the size level (1 or 2) based on the era
            const eraSizeLevel = (era === 1618) ? p.size_1618 : p.size_1444;
            console.log("Size for " + era + " > " + eraSizeLevel)
            const width = (eraSizeLevel === "large") ? 75 : 60;
            const height = (eraSizeLevel === "large") ? 90 : 70;
            const HALF_W = width / 2;

            const sw = this._pixelToLatLng(p.x - HALF_W, p.y);
            const ne = this._pixelToLatLng(p.x + HALF_W, p.y - height);

            const rect = L.rectangle([sw, ne], {
                fillColor: fill,
                fillOpacity: 0.75,
                color: border,
                weight: p.has_port ? 2.5 : 1,
            })

            // 4. Pass the specific owner and era to the popup builder
            rect.bindTooltip(this._popProvince(p, era), {
                direction: "top",
                className: "card-tip",
                opacity: 1,
                sticky: false,
                offset: [0, -4]
            })

            rect.on('click', (e) => {
                L.DomEvent.stopPropagation(e)
                this._togglePin(rect)
            })

            g.addLayer(rect)

            // 5. Update registry with the FRESH rectangle for the current era
            this.markerRegistry.set(`province_${p.id}`, rect)
        }
    }

    _popProvince(p, era) {
        // Force double check of owner based on the era passed in
        const owner = (parseInt(era, 10) === 1618) ? p.owner_1618 : p.owner_1444
        const size = (parseInt(era, 10) === 1618) ? p.size_1618 : p.size_1444
        const shield = owner ? this.realmShields[owner.id] : null

        const tags = []
        if (p.has_port) tags.push('<span class="pt-tag port">⚓ Port</span>')
        if (p.is_gold_province) tags.push('<span class="pt-tag gold">💰 Gold</span>')
        if (p.is_island_province) tags.push('<span class="pt-tag island">🏝 Island</span>')

        return `<div class="card-wrap pt-wrap">
        ${shield ? `<div class="pt-shield"><img src="${shield}" alt="${this._esc(owner.name)}" /></div>` : ""}
        <div class="card-info">
          <div class="card-name">${this._esc(p.name)}</div>
          <div class="card-sub pt-owner">${owner ? this._esc(owner.name) : "Uncolonized"}</div>
          <div class="pt-meta">
            <span>${this._esc(p.area?.name || "—")}</span>
            <span>Size ${size === "large" ? "Large" : "Small"}</span>
          </div>
          ${tags.length ? `<div class="pt-tags">${tags.join("")}</div>` : ""}
        </div>
      </div>`
    }

    // ═══════════════════════════════════════════
    //  POPUP BUILDERS
    // ═══════════════════════════════════════════

    _popRealm(r) {
        return `<div class="mp">
      ${r.shield_image_url ? `<img src="${this._esc(r.shield_image_url)}" class="pp-shield"/>` : ""}
      <h3>👑 ${this._esc(r.name)}</h3>
      <p><b>Capital Area:</b> ${r.capital_area?.name || "None"}</p>
    </div>`
    }


    // ═══════════════════════════════════════════
    //  ERA TOGGLE
    // ═══════════════════════════════════════════
    setEra({params: {era}}) {
        const next = parseInt(era, 10)
        if (next === this.eraValue) return

        this._unpinAll() // This is critical - remove old popups first
        this.eraValue = next // Update the Stimulus value

        this.era1444BtnTarget.classList.toggle("active", next === 1444)
        this.era1618BtnTarget.classList.toggle("active", next === 1618)

        this._setMapImage(next)

        // Now re-render with the new eraValue
        this._renderAreas()
        this._renderProvinces()
    }

    // ═══════════════════════════════════════════
    //  SEARCH
    // ═══════════════════════════════════════════

    _buildSearchIndex() {
        this.allEntities = []

        const addPixel = (type, name, id, x, y) => {
            const ll = this._pixelToLatLng(x, y)
            this.allEntities.push({type, name, id, latLng: ll})
        }

        const addLatLng = (type, name, id, ll) => {
            this.allEntities.push({type, name, id, latLng: ll})
        }

        for (const s of this.mapData.seas) {
            if (s.x != null && s.y != null) addPixel("sea", s.name, s.id, s.x, s.y)
        }
        for (const tn of this.mapData.trade_nodes) {
            if (tn.x != null && tn.y != null) addPixel("trade_node", tn.name, tn.id, tn.x, tn.y)
        }
        for (const p of this.mapData.provinces) {
            if (p.x != null && p.y != null) addPixel("province", p.name, p.id, p.x, p.y)
        }

        for (const a of this.mapData.areas) {
            const ll = this._polyCentroid(a.polygon_coordinates)
            if (ll) addLatLng("area", a.name, a.id, ll)
        }
        for (const r of this.mapData.realms) {
            if (r.capital_area?.polygon_coordinates?.length) {
                const ll = this._polyCentroid(r.capital_area.polygon_coordinates)
                if (ll) addLatLng("realm", r.name, r.id, ll)
            }
        }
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
                   data-lat="${i.latLng.lat}" data-lng="${i.latLng.lng}"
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
        const lat = parseFloat(el.dataset.lat)
        const lng = parseFloat(el.dataset.lng)
        const type = el.dataset.entityType
        const id = el.dataset.entityId

        const zoom = {sea: -1, area: 0, realm: 0, trade_node: 0, province: 1}
        this.map.flyTo([lat, lng], zoom[type] ?? 0, {duration: 0.6})

        const layer = this.markerRegistry.get(`${type}_${id}`)

        setTimeout(() => {
            if (layer) {
                const pinTypes = ['area', 'province', 'trade_node', 'sea']
                if (pinTypes.includes(type)) {
                    this._unpinAll()
                    this._pin(layer)
                    this._pinnedLayer = layer
                } else {
                    layer.openPopup()
                }
            } else if (type === 'realm') {
                // New logic: Find the realm data and open a popup at the coordinates
                const realmData = this.mapData.realms.find(r => r.id == id)
                if (realmData) {
                    L.popup()
                        .setLatLng([lat, lng])
                        .setContent(this._popRealm(realmData))
                        .openOn(this.map)
                }
            }
        }, 700)

        this.closeSearch()
        this.searchTarget.value = ""
    }

    // ═══════════════════════════════════════════
    //  TOOLTIP PINNING
    // ═══════════════════════════════════════════

    _togglePin(layer) {
        if (this._pinnedLayer === layer) {
            this._unpin(layer)
            this._pinnedLayer = null
        } else {
            if (this._pinnedLayer) this._unpin(this._pinnedLayer)
            this._pin(layer)
            this._pinnedLayer = layer
        }
    }

    _pin(layer) {
        const tooltip = layer.getTooltip()
        if (!tooltip) return

        layer.openTooltip()
        // Shadow the prototype's close with a no-op
        tooltip.close = function () {
            return this
        }

        const el = tooltip.getElement()
        if (el) el.classList.add('pinned')
    }

    _unpin(layer) {
        const tooltip = layer.getTooltip()
        if (!tooltip) return

        const el = tooltip.getElement()
        if (el) el.classList.remove('pinned')

        // Remove instance shadow → restores prototype method
        delete tooltip.close
        tooltip.close()
    }

    _unpinAll() {
        if (this._pinnedLayer) {
            this._unpin(this._pinnedLayer)
            this._pinnedLayer = null
        }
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