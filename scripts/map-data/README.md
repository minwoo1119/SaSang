# Map data preprocessing

Sasang renders committed, lightweight SVG path assets. The Flutter app never parses
SHP or GeoJSON at runtime.

```bash
pnpm map:generate
pnpm map:test
```

`generate-maps.mjs` normalizes both Polygon and MultiPolygon features into a
shared view box, sorts regions by stable code, rounds coordinates consistently,
and writes deterministic JSON. Generated files contain the marker
`THIS FILE IS GENERATED. DO NOT EDIT MANUALLY.`

## Korea

- Geometry: National Data Center SGIS nationwide sigungu boundary,
  `bnd_sigungu_00_2025_2Q`, reference date 2025 Q2.
- Identifier: official five-digit legal-district prefix from the Ministry of
  the Interior and Safety Administrative Standard Code system, snapshot joined
  at 2025-06-30. SGIS statistical codes are retained only as source join keys.
- Input: `sources/korea-sigungu-2025-2q.geojson`.
- Output: `assets/maps/korea/regions.json`.

Seoul, Busan, Daegu, Incheon, Gwangju, Daejeon, and Ulsan are merged to their
special/metropolitan-city region. Non-metropolitan cities that are split into
district features, such as Suwon, Cheongju, and Changwon, are also merged to
the parent city region. Shared district boundaries are dissolved during
generation so the app renders only the merged city outlines.

The large source SHP is converted outside the mobile runtime with
`prepare-shapefile.mjs`. A 250-meter deterministic Douglas-Peucker tolerance is
applied while preserving every source ring and its Polygon/MultiPolygon type.
The mobile asset additionally omits projected island polygons smaller than
`0.08` map units. These fragments remain below roughly one screen pixel even at
maximum zoom, while removing them substantially reduces SVG pan and pinch work.
At least one polygon is always retained for every administrative region.

## World

- Geometry: Natural Earth 1:50m Admin-0 Countries, version 5.1.1.
- Identifier: `ISO_A2_EH` (ISO 3166-1 alpha-2).
- Input: `sources/natural-earth-admin0-50m-5.1.1.geojson`.
- Output: `assets/maps/world/countries.json`.

The 1:50m source preserves substantially more coastline and border vertices
than the previous 1:110m asset. `world-country-codes.json` keeps the existing
175-country product set stable so saved visits and progress totals do not
change as a side effect of the geometry upgrade. Source features that share an
ISO code are combined into one Polygon/MultiPolygon region by
`prepare-shapefile.mjs`.

Prepare the committed GeoJSON from the official Natural Earth archive with:

```bash
node scripts/map-data/prepare-shapefile.mjs \
  --shp ne_50m_admin_0_countries.shp \
  --dbf ne_50m_admin_0_countries.dbf \
  --output scripts/map-data/sources/natural-earth-admin0-50m-5.1.1.geojson \
  --code-field ISO_A2_EH \
  --name-field ADMIN \
  --tolerance 0 \
  --include-codes-file scripts/map-data/sources/world-country-codes.json
```

Country display names are localized to Korean during generation with
`Intl.DisplayNames`. The original Natural Earth English name is preserved as
`englishName` so the app can still support English-name search.

Natural Earth features outside the stable country-code set are not assigned an
invented code. Invalid-code features and the exclusion policy are recorded in
the generated asset metadata.

The old Seoul 2015 source and generator remain only as a regression fixture;
the app does not import the Seoul-only generated asset.
