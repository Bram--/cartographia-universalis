import {Controller} from "@hotwired/stimulus"

export default class extends Controller {
    static targets = [
        "container", "search", "results", "searchPanel",
        "loading", "loadingText",
        "era1444Btn", "era1618Btn"
    ]

    static values = {
        url: String,
        internalAppId: String,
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

            console.log("Starting debug fetch...");
            const testHeaders = new Headers();
            testHeaders.append("X-Internal-App-ID", "bram-test-123");

            const res = await fetch(this.urlValue, {
                    headers: {
                        "X-Internal-App-ID": this.internalAppIdValue
                    }
                });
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
        this.loadingTarget.dataset.fadeOut = ""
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
        this._renderAreas()
        this._renderSeas()
        this._renderTradeNodes()
        this._renderProvinces()
    }

    _renderSeas() {
        const g = this.layerGroups.seas
        g.clearLayers()

        for (const sea of this.mapData.seas) {
            if (sea.x == null || sea.y == null) continue

            const ll = this._pixelToLatLng(sea.x, sea.y)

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

    _renderAreas() {
        const g = this.layerGroups.areas
        const era = this.eraValue
        g.clearLayers()

        for (const area of this.mapData.areas) {
            const latLngs = this._polyToLatLngs(area.polygon_coordinates)
            if (!latLngs) continue

            const poly = L.polygon(latLngs, {
                stroke: false,
                fillOpacity: 0,
                interactive: true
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

    _renderTradeNodes() {
        const g = this.layerGroups.tradeNodes
        g.clearLayers()

        for (const tn of this.mapData.trade_nodes) {
            if (tn.x == null || tn.y == null) continue

            const ll = this._pixelToLatLng(tn.x, tn.y)

            const m = L.circle(ll, {
                radius: 60,
                stroke: false,
                fillOpacity: 0,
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

    _renderProvinces() {
        const g = this.layerGroups.provinces
        if (!g) return

        g.clearLayers()

        const era = this.eraValue

        for (const p of this.mapData.provinces) {
            if (p.x == null || p.y == null) continue

            const owner = (era === 1618) ? p.owner_1618 : p.owner_1444

            const eraSizeLevel = (era === 1618) ? p.size_1618 : p.size_1444
            const width = (eraSizeLevel === "large") ? 75 : 60
            const height = (eraSizeLevel === "large") ? 90 : 70
            const HALF_W = width / 2

            const sw = this._pixelToLatLng(p.x - HALF_W, p.y)
            const ne = this._pixelToLatLng(p.x + HALF_W, p.y - height)

            const rect = L.rectangle([sw, ne], {
                stroke: 0,
                fillOpacity: 0,
                weight: p.has_port ? 2.5 : 1,
            })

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
            this.markerRegistry.set(`province_${p.id}`, rect)
        }
    }

    // ═══════════════════════════════════════════
    //  ERA TOGGLE
    // ═══════════════════════════════════════════
    setEra({params: {era}}) {
        const next = parseInt(era, 10)
        if (next === this.eraValue) return

        this._unpinAll()
        this.eraValue = next

        // Toggle active state using data attribute
        if (next === 1444) {
            this.era1444BtnTarget.dataset.active = ""
            delete this.era1618BtnTarget.dataset.active
        } else {
            this.era1618BtnTarget.dataset.active = ""
            delete this.era1444BtnTarget.dataset.active
        }

        this._setMapImage(next)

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
            // We store the normalized name now to avoid re-calculating on every keystroke
            this.allEntities.push({
                type,
                name,
                searchName: this._normalizeStr(name),
                id,
                latLng: ll
            })
        }

        const addLatLng = (type, name, id, ll) => {
            this.allEntities.push({
                type,
                name,
                searchName: this._normalizeStr(name),
                id,
                latLng: ll
            })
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

        // Normalize the user's input query
        const q = this._normalizeStr(this.searchTarget.value.trim())

        if (q.length < 2) {
            this.resultsTarget.classList.add("hidden")
            return
        }

        // Compare against the pre-normalized searchName
        const hits = this.allEntities
            .filter(e => e.searchName.includes(q))
            .slice(0, 30)

        if (!hits.length) {
            this.resultsTarget.innerHTML = this._noResultDiv();
            this.resultsTarget.classList.remove("hidden")
            return
        }

        const icons = {
            sea: "J",
            area: "z",
            realm: "F",
            trade_node: "N",
            province: "t"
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
            html += this._searchResultHeader(icons[type], labels[type])
            for (const item of items) {
                html += this._searchResultItem(item)
            }
        }
        html += this._poweredByDiv()

        this.resultsTarget.innerHTML = html
        this.resultsTarget.classList.remove("hidden")
    }

    closeSearch() {
        this.resultsTarget.classList.add("hidden")
    }

    _handleDocumentClick(e) {
        if (this.hasSearchPanelTarget && !this.searchPanelTarget.contains(e.target)) {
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
    // HTML Builders
    // ═══════════════════════════════════════════
    _popArea(a, era) {
        const r = (parseInt(era, 10) === 1444) ? a.religion_1444 : a.religion_1618;
        const tagClass = "shrink-0 py-1 px-2 rounded text-[10px] font-semibold uppercase tracking-wide shadow-sm";

        // Identity asset (Religion icon or color dot)
        let identityAsset = "";
        if (r?.icon_base64) {
            identityAsset = `<img src="${r.icon_base64}" class="w-12 h-12 object-contain" />`;
        } else if (r?.color) {
            identityAsset = `<div class="w-4 h-4 rounded-full mr-2 mb-2 shadow-sm" style="background:${r.color}"></div>`;
        }

        const tags = [];
        if (a.is_electoral_area) {
            tags.push(`<span class="${tagClass} bg-accent/10 border border-accent/30 text-accent">⚜ Electoral</span>`);
        }

        return `<div class="p-2.5 min-w-45 relative">
            <div class="flex items-center gap-2">
                <span class="font-europa text-text-muted text-lg leading-none">z</span>
                <div class="text-lg font-bold leading-tight text-area">
                    ${this._esc(a.name)}
                </div>
            </div>

            <div class="mt-1.5 flex flex-col gap-0.5">
                <div class="flex items-center gap-1.5 text-sm text-text-primary">
                    <span class="text-text-muted">Religion:</span>
                    <span>${r ? this._esc(r.name) : "None"}</span>
                </div>
                <div class="flex items-center gap-1.5 text-sm text-text-primary">
                    <span class="text-text-muted">Group:</span>
                    <span class="capitalize">${this._esc(r?.group || "None")}</span>
                </div>
                <div class="flex items-center gap-1.5 text-sm text-text-primary">
                    <span class="text-text-muted">Provinces:</span>
                    <span>${a.provinces}</span>
                </div>
            </div>

            ${tags.length ? `<div class="flex gap-1.5 mt-1.5">${tags.join("")}</div>` : ""}

            <div class="absolute bottom-1 right-1 line-height-0">
                ${identityAsset}
            </div>
        </div>`;
    }

    _popProvince(p, era) {
        const owner = (parseInt(era, 10) === 1618) ? p.owner_1618 : p.owner_1444;
        const size = (parseInt(era, 10) === 1618) ? p.size_1618 : p.size_1444;
        const shield = owner ? this.realmShields[owner.id] : null;
        const tagClass = "shrink-0 py-1 px-2 rounded text-[10px] font-semibold uppercase tracking-wide shadow-sm";

        const tags = [];
        if (p.has_port) tags.push(`<span class="${tagClass} bg-info/12 border border-info/30 text-info">⚓ Port</span>`);
        if (p.is_gold_province) tags.push(`<span class="${tagClass} bg-warning/10 border border-warning/35 text-warning">💰 Gold</span>`);
        if (p.is_island_province) tags.push(`<span class="${tagClass} bg-success/12 border border-success/30 text-success">🏝️ Island</span>`);

        return `<div class="p-2.5 min-w-45 relative">
            <div class="flex items-center gap-2">
                <span class="font-europa text-text-muted text-lg leading-none">t</span>
                <div class="text-lg font-bold leading-tight text-province">
                    ${this._esc(p.name)}
                </div>
            </div>
            <div class="mt-1.5 flex flex-col gap-0.5">
                <div class="flex items-center gap-1.5 text-sm text-text-primary">
                    <span class="text-text-muted">Area:</span>
                    <span>${this._esc(p.area?.name || "None")}</span>
                </div>
                <div class="flex items-center gap-1.5 text-sm text-text-primary">
                    <span class="text-text-muted">Owner:</span>
                    <span class="capitalize">${owner ? this._esc(owner.name) : "Uncolonized"}</span>
                </div>
                <div class="flex items-center gap-1.5 text-sm text-text-primary">
                    <span class="text-text-muted">Size:</span>
                    <span class="capitalize">${this._esc(size || "None")}</span>
                </div>
            </div>
            
            ${tags.length ? `<div class="flex gap-1.5 mt-1.5">${tags.join("")}</div>` : ""}

            <div class="absolute bottom-1 right-1 line-height-0">
                ${shield ? `<img src="${shield}" class="w-12 h-12 object-contain" />` : ""}
            </div>
        </div>`;
    }

    _popRealm(r) {
        const era = parseInt(this.eraValue, 10);
        const tax_income = (era === 1444) ? r.tax_income_1444 : r.tax_income_1618;
        const shield = this.realmShields[r.id];

        return `<div class="p-2.5 min-w-45 relative">
            <div class="flex items-center gap-2">
                <span class="font-europa text-text-muted text-lg leading-none">F</span>
                <div class="text-lg font-bold leading-tight text-realm">
                    ${this._esc(r.name)}
                </div>
            </div>

            <div class="mt-1.5 flex flex-col gap-0.5">
                <div class="flex items-center gap-1.5 text-sm text-text-primary">
                    <span class="text-text-muted">Capital Area:</span>
                    <span>${this._esc(r.capital_area?.name || "None")}</span>
                </div>
                <div class="flex items-center gap-1.5 text-sm text-text-primary">
                    <span class="text-text-muted">Tax Income:</span>
                    <div class="flex items-center gap-1">
                        <span>${tax_income || 0}</span>
                        <span class="font-europa text-xs opacity-70">D</span>
                    </div>
                </div>
            </div>

            <div class="absolute bottom-1 right-1 line-height-0">
                ${shield ? `<img src="${shield}" class="w-12 h-12 object-contain" />` : ""}
            </div>
        </div>`;
    }

    _popSea(s) {
        const tagClass = "shrink-0 py-1 px-2 rounded text-[10px] font-semibold uppercase tracking-wide shadow-sm";
        const tag = `<span class="${tagClass} bg-info/12 border border-info/30 text-info">🌊 Open Sea</span>`;

        return `<div class="p-2.5 min-w-45 relative">
            <div class="flex items-center gap-2">
                <span class="font-europa text-text-muted text-lg leading-none">J</span>
                <div class="text-lg font-bold leading-tight text-sea">
                    ${this._esc(s.name)}
                </div>
            </div>

            <div class="mt-1.5 flex flex-col gap-0.5">
                <div class="flex items-center gap-1.5 text-sm text-text-primary">
                    <span class="text-text-muted">Protection:</span>
                    <span>${s.trade_protection_slots ?? "0"} Slots</span>
                </div>
            </div>
            
            <div class="flex gap-1.5 mt-1.5">${tag}</div>

            <div class="absolute bottom-1 right-1 opacity-20 text-4xl select-none leading-none">
                🌊
            </div>
        </div>`;
    }

    _popTradeNode(tn) {
        const isMaritime = tn.is_maritime;
        const icon = isMaritime ? "⚓" : "🏔";
        const label = isMaritime ? "Maritime" : "Inland";

        const tagClass = "shrink-0 py-1 px-2 rounded text-[10px] font-semibold uppercase tracking-wide shadow-sm";
        const tagStyle = isMaritime
            ? "bg-info/12 border border-info/30 text-info"
            : "bg-warning/10 border border-warning/35 text-warning";

        const tag = `<span class="${tagClass} ${tagStyle}">${icon} ${label}</span>`;

        return `<div class="p-2.5 min-w-45 relative">
            <div class="flex items-center gap-2">
                <span class="font-europa text-text-muted text-lg leading-none">N</span>
                <div class="text-lg font-bold leading-tight text-tradenode">
                    ${this._esc(tn.name)}
                </div>
            </div>

            <div class="mt-1.5 flex flex-col gap-0.5">
                <div class="flex items-center gap-1.5 text-sm text-text-primary">
                    <span class="text-text-muted">Location:</span>
                    <span>Trade Center</span>
                </div>
            </div>

            <div class="flex gap-1.5 mt-1.5">${tag}</div>

            <div class="absolute bottom-1 right-1 opacity-20 text-4xl select-none leading-none">
                ${icon}
            </div>
        </div>`;
    }

    _noResultDiv() {
        return '<div class="p-4 text-center text-sm text-text-disabled">No results found</div>';
    }

    _searchResultHeader(icon, label) {
        return `<div class="py-2.5 px-3 text-sm font-bold bg-search-header text-on-search-header">
            <span class="font-europa">${icon}</span>
            <span class="uppercase">${label}</span>
        </div>`;
    }

    _searchResultItem(item) {
        return `<button class="block w-full py-2 px-3 pl-7 bg-transparent border-none text-m text-left cursor-pointer transition-colors duration-100 hover:bg-surface-hover"
               style="color:var(--color-text-secondary)"
               data-action="click->map#flyToResult"
               data-lat="${item.latLng.lat}" data-lng="${item.latLng.lng}"
               data-entity-type="${item.type}"
               data-entity-id="${item.id}">${this._esc(item.name)}</button>`
    }

    _poweredByDiv() {
        return `<div class="relative py-2 px-2 flex items-center justify-center gap-1 text-sm text-text-muted" 
                     style="border-top:1px solid var(--color-border-subtle); background: rgba(0,0,0,0.05)">
            <a href="https://board-law.com/" target="_blank" class="absolute left-3 hover:opacity-80 transition-opacity">
                <img src="https://board-law.com/assets/img/logo.svg" alt="Board Law" class="w-6 h-auto" />
            </a>
            <span>Powered by</span>
            <a href="https://board-law.com/" target="_blank" class="no-underline hover:opacity-80 transition-opacity">
                <span class="font-bold">Board Law</span>
            </a>
        </div>`;
    }

// ═══════════════════════════════════════════
//  UTILITIES
// ═══════════════════════════════════════════
    _esc(s) {
        if (!s) return ""
        const el = document.createElement("span")
        el.textContent = s
        return el.innerHTML
    }

    _normalizeStr(str) {
        return str
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .toLowerCase();
    }
}