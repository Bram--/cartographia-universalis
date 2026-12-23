# Cartographia Universalis: Europa Universalis - The Price of Power Map

### Interactive Map for the Europa Universalis: The Price of Power Board Game

Cartographia Universalis is a free interactive map tool for the **Europa Universalis: The Price of Power** board game by Aegir Games. Search and explore realms, areas, trade nodes, seas, and provinces directly from your browser or mobile device, with printable map views and a mobile-friendly PWA experience. Powered by **Board Law** ([boardlawapp.com](https://www.boardlawapp.com)).

- Search any realm, province, area, sea, or trade node and jump straight to it on the map
- Switch between the 1444 and 1618 maps and toggle religious overlays
- Look up owners, religions, province sizes, trade nodes, and other game data
- Works offline as a Progressive Web App (PWA) for tablets and phones at the game table
- Full admin suite for maintaining map data

---

## Getting Started (Rails 8.1)

This application is built on **Rails 8.1**, leveraging the latest "No-PaaS" features including Solid Cache.

### Prerequisites

- **Ruby:** 3.4.13 (pinned in `.ruby-version`)
- **Rails:** 8.1+
- **Database:** SQLite3

### Local Development Setup

1. **Clone the repository:**

   ```bash
   git clone <repository-url>
   cd cartographia-universalis
   ```

2. **Install dependencies:**

   ```bash
   bundle install
   ```

3. **Prepare the database:**

   Rails 8.1 uses `db:prepare` to handle migrations and schema setup in one go.

   ```bash
   bin/rails db:prepare
   ```

4. **Launch the application:**

   Use the development binary to run the server along with Tailwind/Asset compilers.

   ```bash
   bin/dev
   ```

   Access the map at `http://localhost:3000`.

---

## Custom Rake Tasks

These tasks handle the heavy lifting for map processing, AI coordinate detection, and image analysis.

### Area Management

- **Count Shields:** `rake areas:count_shields`
  Uses Gemini to count shields in cropped area images and stores them in `estimated_provinces`.
- **Crop Polygons:** `rake areas:crop_polygons`
  Crops polygon regions from source maps for all Areas and saves them as individual images.

### Map Generation

- **Generate Grid:** `rake maps:generate`
  Generates a grid overlay map and PDF lookup tables for physical play references.

### Province and Realm Processing

- **Detect AI Coordinates:** `rake provinces:detect_ai_coords TOP=10 YEAR=1444 MODEL=gemini-2.0-flash`
  Uses Gemini to detect x/y coordinates for provinces missing data.
- **Crop Shields:** `rake provinces:crop_shields`
  Crops shield images around verified coordinates.
- **Match Realms (DINOv2):** `rake provinces:match_realms THRESHOLD=0.85 PROVINCE_NAME=Ajuuraan`
  Matches province shield crops to realms using DINOv2 embeddings.
- **Match Realms (Histogram):** `rake provinces:match_realms_histogram`
  Matches province shields using color histogram analysis.
- **Generate Embeddings:** `rake realms:generate_embeddings`
  Generates vector embeddings for realm shield images.
- **Export CSV:** `rake provinces:export_csv OUTPUT=tmp/provinces.csv`
  Exports all provinces, their areas, and realms to a single CSV file.

---

## Application Structure

### Routing

- **Root:** The interactive map is located at the root (`/`) and `map_index_path`.
- **Data API:** The map fetches JSON data from `/map/data`.
- **PWA:** Includes built-in support for Service Workers and Web Manifests for offline/app-like usage.
- **Admin:** A full administrative suite is available at `/admin` for managing:
  - Areas, Eras, Provinces, Realms, Religions, Seas, and Trade Nodes.
  - Reviewing `Problem Reports` submitted by users.

### Tech Stack Highlights

- **Frontend:** Hotwire (Turbo + Stimulus), Tailwind CSS v4, Leaflet for the interactive map.
- **AI Integration:** Uses Gemini (via Google AI) for computer vision tasks (counting shields/detecting coordinates).
- **Machine Learning:** DINOv2 embeddings for visual similarity matching of shields.
- **PWA:** Optimized for mobile and "Add to Home Screen" usage on tablet devices at the game table.

---

## Deployment

This app is designed to be deployed via **Kamal**.

```bash
kamal deploy
```

---

## Screenshots

![Cartographia Universalis interactive map](./screenshots/frontend.png)

![Admin dashboard](./screenshots/dashboard.png)

![Areas management](./screenshots/areas.png)

![Realms management](./screenshots/realms.png)

![Provinces management](./screenshots/provinces.png)

![Trade nodes management](./screenshots/tradenodes.png)
