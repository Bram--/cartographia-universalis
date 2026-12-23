import {Controller} from "@hotwired/stimulus"

export default class extends Controller {
    static targets = [
        "container", "search", "results", "searchPanel",
        "loading", "loadingText",
        "era1444Btn", "era1618Btn", "religionsBtn"
    ]

    static values = {
        url: String,
        internalAppId: String,
        era: {type: Number, default: 1444},
        image1444: String,
        image1618: String,
        boardLawIcon: String,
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
        this._activePopup = null
        this.allEntities = []
        this.entitiesByUid = {}
        this.layerGroups = {}
        this.mapData = null
        this.markerRegistry = new Map()
        this.boardLawIconUrl = this.boardLawIconValue

        this._onDocClick = this._handleDocumentClick.bind(this)
        document.addEventListener("click", this._onDocClick)

        this._onSearchBlur = (e) => {
            if (e.relatedTarget && this.searchPanelTarget.contains(e.relatedTarget)) return
            setTimeout(() => {
                if (this.searchPanelTarget.contains(document.activeElement)) return
                if (this.searchTarget.value.trim().length < 2) this.closeSearch()
            }, 0)
        }
        this.searchTarget.addEventListener("blur", this._onSearchBlur)

        this._onResultsMousedown = (e) => {
            if (e.target.closest("button")) e.preventDefault()
        }
        this.resultsTarget.addEventListener("mousedown", this._onResultsMousedown)

        this._initMap()
        await this._loadData()
    }

    disconnect() {
        document.removeEventListener("click", this._onDocClick)
        if (this._onSearchBlur) {
            this.searchTarget.removeEventListener("blur", this._onSearchBlur)
            this._onSearchBlur = null
        }
        if (this._onResultsMousedown) {
            this.resultsTarget.removeEventListener("mousedown", this._onResultsMousedown)
            this._onResultsMousedown = null
        }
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
            wheelPxPerZoomLevel: 90,
            wheelDebounceTime: 30,
            wheelMinZoomDelta: 0.125,
            zoomAnimation: true,
            zoomAnimationThreshold: 8,
            fadeAnimation: true,
            inertia: true,
            inertiaDeceleration: 2500,
            inertiaMaxSpeed: 1200,
            easeLinearity: 0.15,
            bounceAtZoomLimits: false,
            attributionControl: false,
            zoomControl: false
        })

        L.control.zoom({position: 'bottomleft'}).addTo(this.map)

        const southWest = this.map.unproject([0, h], 0)
        const northEast = this.map.unproject([w, 0], 0)
        this.imageBounds = L.latLngBounds(southWest, northEast)
        this.map.setMaxBounds(this.imageBounds.pad(0.1))

        // Unpin when clicking the map background, but NOT when clicking a tooltip link
        this.map.on('click', (e) => {
            if (!e.originalEvent.target.closest('.card-tip')) {
                this._unpinAll()
            }
        })

        const overlayOpts = {interactive: false, zIndex: 0}

        this._overlays = {}
        if (this.image1444Value) {
            this._overlays[1444] = L.imageOverlay(this.image1444Value, this.imageBounds, {
                ...overlayOpts,
                opacity: this.eraValue === 1444 ? 1 : 0
            }).addTo(this.map)
        }
        if (this.image1618Value) {
            this._overlays[1618] = L.imageOverlay(this.image1618Value, this.imageBounds, {
                ...overlayOpts,
                opacity: this.eraValue === 1618 ? 1 : 0
            }).addTo(this.map)
        }

        this.map.fitBounds(this.imageBounds)

        this.layerGroups = {
            seas: L.layerGroup().addTo(this.map),
            areas: L.layerGroup().addTo(this.map),
            tradeNodes: L.layerGroup().addTo(this.map),
            provinces: L.layerGroup().addTo(this.map),
            religions: L.layerGroup().addTo(this.map)
        }
    }

    // ═══════════════════════════════════════════
    //  DATA LOADING
    // ═══════════════════════════════════════════
    async _loadData() {
        try {
            this.setLoadingText("Loading assets…")

            // Gather images to preload
            const imageUrls = [this.image1444Value, this.image1618Value].filter(u => !!u)

            // Parallel fetch of Map Data and Map Images
            const [response] = await Promise.all([
                fetch(this.urlValue, {headers: {"X-Internal-App-ID": this.internalAppIdValue}}),
                this._preloadImages(imageUrls)
            ]);

            if (!response.ok) throw new Error(`HTTP ${response.status}`)

            this.setLoadingText("Processing data…")
            this.mapData = await response.json()

            this._buildShieldLookup()
            this._buildSearchIndex()
            this._renderAllLayers()
            this._hideLoading()
        } catch (err) {
            console.error("[map] load failed:", err)
            this.setLoadingText("Failed to load map data. Please refresh.")
        }
    }

    // Preload image utility
    _preloadImages(urls) {
        const promises = urls.map(url => {
            return new Promise((resolve) => {
                const img = new Image()
                img.onload = () => resolve(url)
                img.onerror = () => resolve(null) // Resolve anyway to not block app
                img.src = url
            })
        })
        return Promise.all(promises)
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
        for (const r of this.mapData.realms) {
            if (r.shield_base64) this.realmShields[r.id] = r.shield_base64
        }
    }


    // ═══════════════════════════════════════════
    //  SEARCH & INDEXING
    // ═══════════════════════════════════════════
    _buildSearchIndex() {
        this.allEntities = []
        this.entitiesByUid = {}

        const addEntity = (type, name, id, latLng) => {
            const ent = {
                type, id, latLng, name,
                searchName: this._normalizeStr(name)
            }
            ent.searchHtml = this._searchResultItem(ent)
            this.allEntities.push(ent)
            this.entitiesByUid[`${type}_${id}`] = ent
        }

        this.mapData.seas.forEach(s => s.x && addEntity("sea", s.name, s.id, this._pixelToLatLng(s.x, s.y)))
        this.mapData.trade_nodes.forEach(tn => tn.x && addEntity("trade_node", tn.name, tn.id, this._pixelToLatLng(tn.x, tn.y)))
        this.mapData.provinces.forEach(p => p.x && addEntity("province", p.name, p.id, this._pixelToLatLng(p.x, p.y)))
        this.mapData.areas.forEach(a => {
            const ll = this._polyCentroid(a.polygon_coordinates)
            if (ll) addEntity("area", a.name, a.id, ll)
        })
        this.mapData.realms.forEach(r => {
            if (r.capital_area) {
                const ll = this._polyCentroid(r.capital_area.polygon_coordinates)
                if (ll) addEntity("realm", r.name, r.id, ll)
            }
        })
    }

    openSearch() {
        this.searchTarget.focus()
        if (this.searchTarget.value.trim().length < 2) this._showZeroState()
    }

    _showZeroState() {
        this.resultsTarget.innerHTML = this._zeroStateDiv() + this._poweredByDiv()
        this.resultsTarget.classList.remove("hidden")
    }

    onSearch() {
        const q = this._normalizeStr(this.searchTarget.value.trim())
        if (q.length < 2) {
            if (document.activeElement === this.searchTarget) return this._showZeroState()
            return this.closeSearch()
        }

        const hits = this.allEntities.filter(e => e.searchName.includes(q)).slice(0, 30)
        if (!hits.length) {
            this.resultsTarget.innerHTML = this._noResultDiv() + this._poweredByDiv()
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
        hits.forEach(h => (grouped[h.type] ||= []).push(h))

        let html = ""
        for (const [type, items] of Object.entries(grouped)) {
            html += this._searchResultHeader(icons[type], labels[type])
            items.forEach(i => html += i.searchHtml)
        }
        this.resultsTarget.innerHTML = html + this._poweredByDiv()
        this.resultsTarget.classList.remove("hidden")
    }

    closeSearch() {
        this.resultsTarget.classList.add("hidden")
    }

    flyToResult(e) {
        L.DomEvent.stopPropagation(e)
        const d = e.currentTarget.dataset
        const lat = parseFloat(d.lat), lng = parseFloat(d.lng),
            type = d.entityType, id = d.entityId

        const zoom = {sea: -1, area: 0, realm: 0, trade_node: 0, province: 1}
        const targetZoom = zoom[type] ?? 0
        const currentZoom = this.map.getZoom()
        const duration = 0.35 + 0.09 * Math.abs(targetZoom - currentZoom)
            + 0.04 * Math.min(this.map.distance(this.map.getCenter(), L.latLng(lat, lng)) / 1000, 6)
        const reducedMotion = window.matchMedia?.("(prefers-reduced-motion: reduce)").matches

        const done = () => {
            const layer = this.markerRegistry.get(`${type}_${id}`)
            this._unpinAll()

            if (layer) {
                this._pin(layer)
            } else if (type === 'realm') {
                const realm = this.mapData.realms.find(r => r.id == id)
                if (realm) {
                    this._activePopup = L.popup({
                        className: 'card-tip',
                        minWidth: 200
                    })
                        .setLatLng([lat, lng])
                        .setContent(this._popRealm(realm))
                        .openOn(this.map)
                }
            }
        }

        if (reducedMotion) {
            this.map.setView([lat, lng], targetZoom, {animate: false})
            done()
            return
        }

        this.map.once("moveend", done)
        this.map.flyTo([lat, lng], targetZoom, {
            duration: Math.min(duration, 1.6),
            easeLinearity: 0.15
        })

        this.closeSearch()
        this.searchTarget.value = ""
    }

    // ═══════════════════════════════════════════
    //  RENDERING
    // ═══════════════════════════════════════════
    _getTooltipOptions() {
        return {
            direction: "top",
            className: "card-tip",
            opacity: 1,
            sticky: false,
            offset: [0, -4],
            interactive: true, // Enables click events inside the tooltip
            pane: 'popupPane'
        }
    }

    _renderAllLayers() {
        this.markerRegistry.clear()
        this._renderAreas()
        this._renderSeas()
        this._renderTradeNodes()
        this._renderProvinces()
        this._renderReligions()
    }

    _renderSeas() {
        const g = this.layerGroups.seas;
        g.clearLayers()
        this.mapData.seas.forEach(s => {
            if (!s.x) return
            const m = L.circle(this._pixelToLatLng(s.x, s.y), {
                radius: 200,
                stroke: false,
                fillOpacity: 0,
                interactive: true
            })
            m.bindTooltip(this._popSea(s), this._getTooltipOptions())
            m.on('click', (e) => {
                L.DomEvent.stopPropagation(e);
                this._togglePin(m);
            })
            g.addLayer(m);
            this.markerRegistry.set(`sea_${s.id}`, m)
        })
    }

    _renderAreas() {
        const g = this.layerGroups.areas;
        g.clearLayers()
        const era = this.eraValue
        this.mapData.areas.forEach(a => {
            const latLngs = this._polyToLatLngs(a.polygon_coordinates)
            if (!latLngs) return
            const p = L.polygon(latLngs, {
                stroke: false,
                fillOpacity: 0,
                interactive: true
            })
            p.bindTooltip(this._popArea(a, era), this._getTooltipOptions())
            p.on('click', (e) => {
                L.DomEvent.stopPropagation(e);
                this._togglePin(p);
            })
            g.addLayer(p);
            this.markerRegistry.set(`area_${a.id}`, p)
        })
    }

    _renderTradeNodes() {
        const g = this.layerGroups.tradeNodes;
        g.clearLayers()
        this.mapData.trade_nodes.forEach(tn => {
            if (!tn.x) return
            const m = L.circle(this._pixelToLatLng(tn.x, tn.y), {
                radius: 60,
                stroke: false,
                fillOpacity: 0,
                interactive: true
            })
            m.bindTooltip(this._popTradeNode(tn), this._getTooltipOptions())
            m.on('click', (e) => {
                L.DomEvent.stopPropagation(e);
                this._togglePin(m);
            })
            g.addLayer(m);
            this.markerRegistry.set(`trade_node_${tn.id}`, m)
        })
    }

    _renderProvinces() {
        const g = this.layerGroups.provinces;
        if (!g) return;
        g.clearLayers()
        const era = this.eraValue
        this.mapData.provinces.forEach(p => {
            if (!p.x) return
            const eraSize = (era === 1618) ? p.size_1618 : p.size_1444
            const w = (eraSize === "large") ? 75 : 60,
                h = (eraSize === "large") ? 90 : 70
            const sw = this._pixelToLatLng(p.x - (w / 2), p.y)
            const ne = this._pixelToLatLng(p.x + (w / 2), p.y - h)
            const rect = L.rectangle([sw, ne], {stroke: 0, fillOpacity: 0})
            rect.bindTooltip(this._popProvince(p, era), this._getTooltipOptions())
            rect.on('click', (e) => {
                L.DomEvent.stopPropagation(e);
                this._togglePin(rect);
            })
            g.addLayer(rect);
            this.markerRegistry.set(`province_${p.id}`, rect)
        })
    }

    _renderReligions() {
        const g = this.layerGroups.religions;
        if (!g) return;
        g.clearLayers();

        const era = this.eraValue;
        this.mapData.areas.forEach(a => {
            const r = (era === 1444) ? a.religion_1444 : a.religion_1618;
            if (!r) return;

            const latLngs = this._polyToLatLngs(a.polygon_coordinates);
            if (!latLngs) return;

            const color = r.color || "#444444";

            L.polygon(latLngs, {
                stroke: true,
                color: color,
                weight: 2,
                opacity: 1,
                fillColor: color,
                fillOpacity: 0.7,
                interactive: false
            }).addTo(g);
        });

        if (!this.religionsBtnTarget.hasAttribute('data-active')) {
            this.map.removeLayer(g);
        }
    }

    setEra({params: {era}}) {
        const next = parseInt(era, 10);
        if (next === this.eraValue) return
        this._unpinAll();
        this.eraValue = next
        this.era1444BtnTarget.toggleAttribute('data-active', next === 1444)
        this.era1618BtnTarget.toggleAttribute('data-active', next === 1618)
        this._overlays[1444].setOpacity(next === 1444 ? 1 : 0)
        this._overlays[1618].setOpacity(next === 1618 ? 1 : 0)
        this._renderAreas()
        this._renderProvinces()
        this._renderReligions();
    }

    toggleReligions() {
        const g = this.layerGroups.religions;
        if (this.map.hasLayer(g)) {
            this.religionsBtnTarget.toggleAttribute('data-active', false)
            this.religionsBtnTarget.innerHTML = "Show Religions"

            this.map.removeLayer(g);
        } else {
            this.religionsBtnTarget.toggleAttribute('data-active', true)
            console.log(this.religionsBtnTarget.getAttribute('data-active'))
            this.religionsBtnTarget.innerHTML = "Hide Religions"
            this.map.addLayer(g);
        }
    }

    // ═══════════════════════════════════════════
    //  PINNING
    // ═══════════════════════════════════════════
    _togglePin(layer) {
        if (this._pinnedLayer === layer) {
            this._unpinAll()
        } else {
            this._unpinAll();
            this._pin(layer)
        }
    }

    _pin(layer) {
        const tooltip = layer.getTooltip();
        if (!tooltip) return
        this._pinnedLayer = layer
        layer.openTooltip()
        tooltip.close = function () {
            return this
        } // Locking the tooltip open
        const el = tooltip.getElement()
        if (el) {
            el.classList.add('pinned')
            el.style.pointerEvents = 'auto' // Crucial for clicking links
        }
    }

    _unpinAll() {
        if (this._pinnedLayer) {
            const tooltip = this._pinnedLayer.getTooltip()
            if (tooltip) {
                const el = tooltip.getElement();
                if (el) el.classList.remove('pinned')
                delete tooltip.close
                this._pinnedLayer.closeTooltip()
            }
            this._pinnedLayer = null
        }
        if (this._activePopup) {
            this.map.closePopup(this._activePopup);
            this._activePopup = null
        }
    }

    _handleDocumentClick(e) {
        if (this.hasSearchPanelTarget && !this.searchPanelTarget.contains(e.target)) this.closeSearch()
    }

    // ═══════════════════════════════════════════
    //  HTML BUILDERS
    // ═══════════════════════════════════════════
    _entityLink(type, id, name) {
        const ent = this.entitiesByUid[`${type}_${id}`]
        if (!ent) return this._esc(name)
        // Mousedown ensures navigation fires BEFORE the map.click unpins the tooltip
        return `<span class="text-accent underline cursor-pointer font-bold" 
                      data-action="mousedown->map#flyToResult" 
                      data-lat="${ent.latLng.lat}" data-lng="${ent.latLng.lng}" 
                      data-entity-type="${type}" data-entity-id="${id}">${this._esc(name)}</span>`
    }

    _popArea(a, era) {
        const r = (era === 1444) ? a.religion_1444 : a.religion_1618
        return `<div class="p-2.5 min-w-45 relative">
            <div class="flex items-center gap-2"><span class="font-europa text-text-muted text-lg">z</span><div class="text-lg font-bold text-area">${this._esc(a.name)}</div></div>
            <div class="mt-1.5 text-sm">
                <div><span class="text-text-muted">Religion:</span> ${r ? this._esc(r.name) : "None"}</div>
                <div><span class="text-text-muted">Provinces:</span> ${a.provinces}</div>
            </div>
            ${r?.icon_base64 ? `<div class="absolute bottom-1 right-1"><img src="${r.icon_base64}" class="w-10 h-auto" /></div>` : ""}
        </div>`
    }

    _popProvince(p, era) {
        const owner = (era === 1618) ? p.owner_1618 : p.owner_1444
        const shield = owner ? this.realmShields[owner.id] : null

        // Prepare attribute flags
        const flags = []
        if (p.has_port) flags.push('<span class="text-blue-400">Port</span>')
        if (p.is_island_province) flags.push('<span class="text-cyan-400">Island</span>')
        if (p.is_gold_province) flags.push('<span class="text-yellow-500 font-bold italic">Gold</span>')

        const flagsHtml = flags.length > 0
            ? `<div class="mt-2 pt-2 border-t border-white/10 flex gap-2 text-[10px] uppercase font-bold tracking-widest">${flags.join('<span class="text-text-disabled">•</span>')}</div>`
            : ""

        return `<div class="p-2.5 min-w-45 relative">
        <div class="flex items-center gap-2">
            <span class="font-europa text-text-muted text-lg">t</span>
            <div class="text-lg font-bold text-province">${this._esc(p.name)}</div>
        </div>
        <div class="mt-1.5 text-sm">
            <div><span class="text-text-muted">Area:</span> ${this._entityLink("area", p.area?.id, p.area?.name)}</div>
            <div><span class="text-text-muted">Owner:</span> ${owner ? this._entityLink("realm", owner.id, owner.name) : "Uncolonized"}</div>
        </div>
        
        ${flagsHtml}

        ${shield ? `<div class="absolute bottom-1 right-1"><img src="${shield}" class="w-10 h-auto" /></div>` : ""}
    </div>`
    }

    _popRealm(r) {
        const era = this.eraValue
        const tax = (era === 1444) ? r.tax_income_1444 : r.tax_income_1618
        const provinces = (era === 1444 ? r.provinces_1444 : r.provinces_1618).map(p => this._entityLink("province", p.id, p.name)).join(', ')
        return `<div class="p-2.5 min-w-45 relative">
            <div class="flex items-center gap-2"><span class="font-europa text-text-muted text-lg">F</span><div class="text-lg font-bold text-realm">${this._esc(r.name)}</div></div>
            <div class="mt-1.5 text-sm">
                <div><span class="text-text-muted">Capital Area:</span> ${this._entityLink("area", r.capital_area?.id, r.capital_area?.name)}</div>
                <div><span class="text-text-muted">Tax value:</span> ${tax || 0} <span class="font-europa">D</span></div>
                
                <div class="flex items-start gap-1.5 text-sm text-text-primary pr-14">
                    <span class="text-text-muted whitespace-nowrap">Provinces:</span>
                    <div class="leading-tight text-base">
                        ${provinces}
                    </div>
                </div>
            </div>
            ${this.realmShields[r.id] ? `<div class="absolute bottom-1 right-1"><img src="${this.realmShields[r.id]}" class="w-12 h-auto" /></div>` : ""}
        </div>`
    }

    _popSea(s) {
        return `<div class="p-2.5 min-w-45 relative">
            <div class="flex items-center gap-2"><span class="font-europa text-text-muted text-lg">J</span><div class="text-lg font-bold text-sea">${this._esc(s.name)}</div></div>
            <div class="mt-1.5 text-sm"><div><span class="text-text-muted">Protection Slots:</span> ${s.trade_protection_slots ?? 0}</div></div>
        </div>`
    }

    _popTradeNode(tn) {
        return `<div class="p-2.5 min-w-45 relative">
            <div class="flex items-center gap-2"><span class="font-europa text-text-muted text-lg">N</span><div class="text-lg font-bold text-tradenode">${this._esc(tn.name)}</div></div>
            <div class="mt-1.5 text-sm"><div><span class="text-text-muted">Type:</span> ${tn.is_maritime ? 'Maritime' : 'Inland'}</div></div>
        </div>`
    }

    // ═══════════════════════════════════════════
    //  UTILITIES
    // ═══════════════════════════════════════════
    _pixelToLatLng(x, y) {
        return this.map.unproject([x, y], 0)
    }

    _normalizedToPixel(nx, ny) {
        return [(nx / 1000) * this.imageWidthValue, (ny / 1000) * this.imageHeightValue]
    }

    _polyToLatLngs(coords) {
        return coords?.map(([nx, ny]) => this._pixelToLatLng(...this._normalizedToPixel(nx, ny)))
    }

    _polyCentroid(coords) {
        if (!coords?.length) return null;
        let x = 0, y = 0;
        coords.forEach(c => {
            x += c[0];
            y += c[1]
        });
        return this._pixelToLatLng(...this._normalizedToPixel(x / coords.length, y / coords.length))
    }

    _esc(s) {
        const e = document.createElement("span");
        e.textContent = s;
        return e.innerHTML
    }

    _normalizeStr(s) {
        return s ? s.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase() : ""
    }

    _searchResultItem(i) {
        return `<button class="block w-full py-2 px-3 pl-7 text-left cursor-pointer hover:bg-surface-hover bg-transparent border-none" data-action="click->map#flyToResult" data-lat="${i.latLng.lat}" data-lng="${i.latLng.lng}" data-entity-type="${i.type}" data-entity-id="${i.id}">${this._esc(i.name)}</button>`
    }

    _searchResultHeader(i, l) {
        return `<div class="py-2 px-3 text-sm font-bold bg-search-header text-on-search-header uppercase"><span class="font-europa">${i}</span> ${l}</div>`
    }

    _noResultDiv() {
        return '<div class="p-4 text-center text-sm text-text-disabled">No results found</div>'
    }

    _zeroStateDiv() {
        const examples = ["Paris", "Venice", "Constantinople", "Baltic", "Spain"]
        const chips = examples.map(name => {
            const hit = this.allEntities.find(e => e.searchName.startsWith(this._normalizeStr(name)))
            const attrs = hit
                ? `data-lat="${hit.latLng.lat}" data-lng="${hit.latLng.lng}" data-entity-type="${hit.type}" data-entity-id="${hit.id}"`
                : `data-search-example="${name}"`
            const action = hit ? "click->map#flyToResult" : "click->map#searchExample"
            return `<button class="px-2 py-0.5 text-xs border border-border rounded-full text-text-secondary hover:bg-surface-hover hover:text-accent cursor-pointer transition-colors" data-action="${action}" ${attrs}>${name}</button>`
        }).join("")
        return `<div class="p-3 text-center">` +
            `<div class="text-sm text-text-secondary">Search realms, areas, trade nodes, seas and provinces.</div>` +
            `<div class="text-xs text-text-muted mt-1">Jump straight to a place:</div>` +
            `<div class="flex flex-wrap gap-1.5 justify-center mt-2">${chips}</div>` +
            `</div>`
    }

    searchExample(e) {
        this.searchTarget.value = e.currentTarget.dataset.searchExample
        this.onSearch()
        this.searchTarget.focus()
    }

    _poweredByDiv() {
        return `<a href="https://www.boardlawapp.com" target="_blank" rel="noopener" class="powered-by flex items-center justify-center gap-2 px-3 py-2.5 border-t border-border text-text-secondary no-underline transition-colors">` +
            `<img src="${this.boardLawIconUrl}" alt="Board Law" class="w-7 h-7 shrink-0 object-contain">` +
            `<span class="text-left leading-tight">` +
            `<span class="block text-sm font-bold text-text-primary">Powered by Board Law</span>` +
            `<span class="block text-xs text-text-muted">Instant rules answers for every game on your shelf</span>` +
            `</span>` +
            `</a>`
    }
}

