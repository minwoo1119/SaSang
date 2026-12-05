import { readFileSync } from "node:fs";
import { readFile, writeFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import polygonClipping from "polygon-clipping";

const KOREA_INPUT = new URL(
  "./sources/korea-sigungu-2025-2q.geojson",
  import.meta.url,
);
const WORLD_INPUT = new URL(
  "./sources/natural-earth-admin0-50m-5.1.1.geojson",
  import.meta.url,
);
const WORLD_COUNTRY_CODES = JSON.parse(
  readFileSync(
    new URL("./sources/world-country-codes.json", import.meta.url),
    "utf8",
  ),
);
const KOREA_CODES = JSON.parse(
  readFileSync(
    new URL("./sources/korea-official-code-map-2025.json", import.meta.url),
    "utf8",
  ),
).regions;
const KOREA_LOCALIZATIONS = JSON.parse(
  readFileSync(
    new URL("./sources/korea-region-localizations.json", import.meta.url),
    "utf8",
  ),
);
const KOREA_OUTPUT = new URL(
  "../../assets/maps/korea/regions.json",
  import.meta.url,
);
const WORLD_OUTPUT = new URL(
  "../../assets/maps/world/countries.json",
  import.meta.url,
);

const MERGED_SPECIAL_AND_METROPOLITAN_CITY_CODES = new Set([
  "11",
  "26",
  "27",
  "28",
  "29",
  "30",
  "31",
]);
const KOREAN_REGION_NAMES = new Intl.DisplayNames(["ko"], { type: "region" });
const JAPANESE_REGION_NAMES = new Intl.DisplayNames(["ja"], { type: "region" });
const SIMPLIFIED_CHINESE_REGION_NAMES = new Intl.DisplayNames(["zh-CN"], {
  type: "region",
});

export const MAP_CONFIGS = {
  korea: {
    viewBox: { width: 360, height: 520, padding: 12 },
    minimumProjectedPolygonSize: 0.08,
    codePattern: /^\d{5}$/,
    regionProperties: KOREA_CODES,
    regionLocalizations: KOREA_LOCALIZATIONS.regions,
    provinceLocalizations: KOREA_LOCALIZATIONS.provinces,
    mergeByProvinceCodes: MERGED_SPECIAL_AND_METROPOLITAN_CITY_CODES,
    mergeCityDistricts: true,
    metadata: {
      version: "sgis-sigungu-2025-2q-v7",
      generatedAt: "2025-06-30T00:00:00.000Z",
      source:
        "https://www.data.go.kr/data/15129688/fileData.do (bnd_sigungu_00_2025_2Q)",
      license: "이용허락범위 제한 없음",
      referenceDate: "2025 Q2",
      identifierPolicy:
        "Official five-digit legal-district prefix from code.go.kr; Seoul, Busan, Daegu, Incheon, Gwangju, Daejeon, and Ulsan are represented by their five-digit special/metropolitan-city codes; non-metropolitan cities split into districts named '{city} {district-gu}' are represented by the parent city code with shared district boundaries dissolved",
      localizationVersion: KOREA_LOCALIZATIONS.metadata.version,
      localizationPolicy:
        "Korean identity names are paired with reviewed English, Japanese, and Simplified Chinese display names by the generated five-digit region code; province names use the same language-specific lookup",
      excludedFeatures: [],
    },
  },
  world: {
    geographic: true,
    viewBox: { width: 720, height: 360, padding: 10 },
    minimumProjectedPolygonSize: 0,
    codePattern: /^[A-Z]{2}$/,
    regionProperties: null,
    metadata: {
      version: "natural-earth-admin0-5.1.1-50m-v1",
      generatedAt: "2026-12-05T00:00:00.000Z",
      source:
        "https://naciscdn.org/naturalearth/50m/cultural/ne_50m_admin_0_countries.zip",
      license: "CC0-1.0 / public domain",
      referenceDate: "Natural Earth 5.1.1",
      identifierPolicy:
        "ISO 3166-1 alpha-2 (ISO_A2_EH); the existing 175-country product set is preserved while duplicate source features sharing a code are combined; display names are localized to Korean, Japanese, and Simplified Chinese with Intl.DisplayNames and original names are preserved as englishName",
      countryCodeSetVersion: WORLD_COUNTRY_CODES.metadata.version,
      excludedFeatures: ["Northern Cyprus", "Siachen Glacier", "Somaliland"],
    },
    localizeNamesToKorean: true,
  },
};

function polygonsFromGeometry(geometry) {
  if (geometry.type === "Polygon") return [geometry.coordinates];
  if (geometry.type === "MultiPolygon") return geometry.coordinates;
  throw new Error(`Unsupported geometry type: ${geometry.type}`);
}

function dissolvePolygons(polygons) {
  if (polygons.length === 0) return [];
  return polygonClipping.union(...polygons).map(([outerRing]) => [outerRing]);
}

function formatNumber(value) {
  return Number(value.toFixed(2)).toString();
}

function signedRingArea(ring) {
  let area = 0;
  for (let index = 0; index < ring.length - 1; index += 1) {
    area +=
      ring[index][0] * ring[index + 1][1] - ring[index + 1][0] * ring[index][1];
  }
  return area / 2;
}

function pointInRing(point, ring) {
  let inside = false;
  for (
    let current = 0, previous = ring.length - 1;
    current < ring.length;
    previous = current++
  ) {
    const [x, y] = ring[current];
    const [previousX, previousY] = ring[previous];
    if (
      y > point[1] !== previousY > point[1] &&
      point[0] < ((previousX - x) * (point[1] - y)) / (previousY - y) + x
    ) {
      inside = !inside;
    }
  }
  return inside;
}

function pointInPolygon(point, polygon) {
  return (
    pointInRing(point, polygon[0]) &&
    polygon.slice(1).every((hole) => !pointInRing(point, hole))
  );
}

function representativePoint(polygon) {
  const ring = polygon[0];
  const area = signedRingArea(ring);
  if (area !== 0) {
    let x = 0;
    let y = 0;
    for (let index = 0; index < ring.length - 1; index += 1) {
      const cross =
        ring[index][0] * ring[index + 1][1] -
        ring[index + 1][0] * ring[index][1];
      x += (ring[index][0] + ring[index + 1][0]) * cross;
      y += (ring[index][1] + ring[index + 1][1]) * cross;
    }
    const centroid = [x / (6 * area), y / (6 * area)];
    if (pointInPolygon(centroid, polygon)) return centroid;
  }

  const xs = ring.map(([x]) => x);
  const ys = ring.map(([, y]) => y);
  const minX = Math.min(...xs);
  const maxX = Math.max(...xs);
  const minY = Math.min(...ys);
  const maxY = Math.max(...ys);
  const center = [(minX + maxX) / 2, (minY + maxY) / 2];
  let best = null;
  let bestDistance = Infinity;
  for (let row = 0; row <= 32; row += 1) {
    for (let column = 0; column <= 32; column += 1) {
      const candidate = [
        minX + ((maxX - minX) * (column + 0.5)) / 33,
        minY + ((maxY - minY) * (row + 0.5)) / 33,
      ];
      if (!pointInPolygon(candidate, polygon)) continue;
      const distance =
        (candidate[0] - center[0]) ** 2 + (candidate[1] - center[1]) ** 2;
      if (distance < bestDistance) {
        best = candidate;
        bestDistance = distance;
      }
    }
  }
  return best ?? ring[0];
}

function getProjectedPolygonSize(polygon, project) {
  const points = polygon.flatMap((ring) => ring).map(project);
  const xs = points.map(([x]) => x);
  const ys = points.map(([, y]) => y);
  return Math.max(
    Math.max(...xs) - Math.min(...xs),
    Math.max(...ys) - Math.min(...ys),
  );
}

function filterProjectedPolygons(polygons, project, minimumSize) {
  if (!minimumSize) return polygons;

  const polygonsWithSize = polygons.map((polygon) => ({
    polygon,
    size: getProjectedPolygonSize(polygon, project),
  }));
  const visiblePolygons = polygonsWithSize
    .filter(({ size }) => size >= minimumSize)
    .map(({ polygon }) => polygon);

  if (visiblePolygons.length > 0) return visiblePolygons;
  return [
    polygonsWithSize.reduce((largest, current) =>
      current.size > largest.size ? current : largest,
    ).polygon,
  ];
}

function mergedFeature(code, properties, polygons, config) {
  const coordinates = dissolvePolygons(polygons);
  return {
    geometry: {
      type: coordinates.length === 1 ? "Polygon" : "MultiPolygon",
      coordinates: coordinates.length === 1 ? coordinates[0] : coordinates,
    },
    properties,
  };
}

function normalizeFeatures(source, config) {
  const normalized = source.features.map(({ geometry, properties }) => ({
    geometry,
    properties: config.regionProperties?.[properties.code] ?? properties,
  }));

  let features = normalized;
  if (config.mergeByProvinceCodes) {
    const merged = new Map();
    const retained = [];
    for (const feature of features) {
      const { provinceCode, provinceName } = feature.properties;
      if (!config.mergeByProvinceCodes.has(provinceCode)) {
        retained.push(feature);
        continue;
      }
      const code = `${provinceCode}000`;
      const current = merged.get(code) ?? {
        polygons: [],
        properties: { code, name: provinceName },
      };
      current.polygons.push(...polygonsFromGeometry(feature.geometry));
      merged.set(code, current);
    }
    features = [
      ...retained,
      ...[...merged.entries()].map(([code, { properties, polygons }]) =>
        mergedFeature(code, properties, polygons, config),
      ),
    ];
  }

  if (!config.mergeCityDistricts) return features;

  const cityMerged = new Map();
  const cityRetained = [];
  for (const feature of features) {
    const { code, name, provinceCode, provinceName } = feature.properties;
    const cityMatch = /^(.+시)\s+.+구$/.exec(name);
    if (!cityMatch) {
      cityRetained.push(feature);
      continue;
    }
    const cityName = cityMatch[1];
    const cityCode = `${code.slice(0, 4)}0`;
    const current = cityMerged.get(cityCode) ?? {
      polygons: [],
      properties: {
        code: cityCode,
        name: cityName,
        provinceCode,
        provinceName,
      },
    };
    current.polygons.push(...polygonsFromGeometry(feature.geometry));
    cityMerged.set(cityCode, current);
  }
  return [
    ...cityRetained,
    ...[...cityMerged.entries()].map(([code, { properties, polygons }]) =>
      mergedFeature(code, properties, polygons, config),
    ),
  ];
}

function localizeRegionProperties(properties, config) {
  if (config.regionLocalizations) {
    const localization = config.regionLocalizations[properties.code];
    if (!localization) {
      throw new Error(`Missing localization for region ${properties.code}.`);
    }
    if (localization.name !== properties.name) {
      throw new Error(
        `Localization name mismatch for ${properties.code}: ${localization.name} != ${properties.name}.`,
      );
    }
    let localized = { ...properties, ...localization };
    if (properties.provinceCode) {
      const province = config.provinceLocalizations?.[properties.provinceCode];
      if (!province) {
        throw new Error(
          `Missing localization for province ${properties.provinceCode}.`,
        );
      }
      if (province.name !== properties.provinceName) {
        throw new Error(
          `Province localization name mismatch for ${properties.provinceCode}: ${province.name} != ${properties.provinceName}.`,
        );
      }
      localized = {
        ...localized,
        englishProvinceName: province.englishName,
        japaneseProvinceName: province.japaneseName,
        simplifiedChineseProvinceName: province.simplifiedChineseName,
      };
    }
    return localized;
  }
  if (!config.localizeNamesToKorean) return properties;
  const koreanName = KOREAN_REGION_NAMES.of(properties.code);
  if (!koreanName || koreanName === properties.code) return properties;
  return {
    ...properties,
    englishName: properties.name,
    japaneseName: JAPANESE_REGION_NAMES.of(properties.code),
    simplifiedChineseName: SIMPLIFIED_CHINESE_REGION_NAMES.of(properties.code),
    name: koreanName,
  };
}

export function generateMap(source, config) {
  if (source.type !== "FeatureCollection") {
    throw new Error("Map source must be a GeoJSON FeatureCollection.");
  }
  const includedFeatures = normalizeFeatures(source, config)
    .filter(({ properties }) => config.codePattern.test(properties.code))
    .map(({ geometry, properties }) => ({
      geometry,
      properties: localizeRegionProperties(properties, config),
    }));
  const points = includedFeatures.flatMap(({ geometry }) =>
    polygonsFromGeometry(geometry).flat(2),
  );
  const minX = Math.min(...points.map(([x]) => x));
  const maxX = Math.max(...points.map(([x]) => x));
  const minY = Math.min(...points.map(([, y]) => y));
  const maxY = Math.max(...points.map(([, y]) => y));
  const { width, height, padding } = config.viewBox;
  const scale = Math.min(
    (width - padding * 2) / (maxX - minX),
    (height - padding * 2) / (maxY - minY),
  );
  const originX = (width - (maxX - minX) * scale) / 2;
  const originY = (height - (maxY - minY) * scale) / 2;
  const project = ([x, y]) => [
    originX + (x - minX) * scale,
    originY + (maxY - y) * scale,
  ];
  const regions = includedFeatures
    .map(({ geometry, properties }) => {
      if (
        typeof properties.code !== "string" ||
        typeof properties.name !== "string" ||
        properties.name.length === 0
      ) {
        throw new Error("Every region requires a code and name.");
      }
      const sourcePolygons = polygonsFromGeometry(geometry);
      const polygons = filterProjectedPolygons(
        sourcePolygons,
        project,
        config.minimumProjectedPolygonSize,
      );
      const primaryPolygon = polygons.reduce((largest, polygon) =>
        Math.abs(signedRingArea(polygon[0])) >
        Math.abs(signedRingArea(largest[0]))
          ? polygon
          : largest,
      );
      const anchor = project(representativePoint(primaryPolygon));
      const anchorPoints = primaryPolygon.flatMap((ring) => ring).map(project);
      const anchorXs = anchorPoints.map(([x]) => x);
      const anchorYs = anchorPoints.map(([, y]) => y);
      const projectedPoints = polygons.flat(2).map(project);
      const projectedXs = projectedPoints.map(([x]) => x);
      const projectedYs = projectedPoints.map(([, y]) => y);
      const bounds = {
        x: Number(Math.min(...projectedXs).toFixed(2)),
        y: Number(Math.min(...projectedYs).toFixed(2)),
        width: Number(
          (Math.max(...projectedXs) - Math.min(...projectedXs)).toFixed(2),
        ),
        height: Number(
          (Math.max(...projectedYs) - Math.min(...projectedYs)).toFixed(2),
        ),
      };
      const path = polygons
        .flatMap((polygon) => polygon)
        .map(
          (ring) =>
            ring
              .map((coordinate, index) => {
                const [x, y] = project(coordinate);
                return `${index === 0 ? "M" : "L"}${formatNumber(x)} ${formatNumber(y)}`;
              })
              .join(" ") + " Z",
        )
        .join(" ");
      return {
        code: properties.code,
        name: properties.name,
        ...(properties.englishName
          ? { englishName: properties.englishName }
          : {}),
        ...(properties.japaneseName
          ? { japaneseName: properties.japaneseName }
          : {}),
        ...(properties.simplifiedChineseName
          ? { simplifiedChineseName: properties.simplifiedChineseName }
          : {}),
        ...(properties.provinceCode
          ? {
              provinceCode: properties.provinceCode,
              provinceName: properties.provinceName,
              englishProvinceName: properties.englishProvinceName,
              japaneseProvinceName: properties.japaneseProvinceName,
              simplifiedChineseProvinceName:
                properties.simplifiedChineseProvinceName,
            }
          : {}),
        geometryType: polygons.length === 1 ? "Polygon" : "MultiPolygon",
        polygonCount: polygons.length,
        bounds,
        anchor: {
          x: Number(anchor[0].toFixed(2)),
          y: Number(anchor[1].toFixed(2)),
        },
        anchorBounds: {
          x: Number(Math.min(...anchorXs).toFixed(2)),
          y: Number(Math.min(...anchorYs).toFixed(2)),
          width: Number(
            (Math.max(...anchorXs) - Math.min(...anchorXs)).toFixed(2),
          ),
          height: Number(
            (Math.max(...anchorYs) - Math.min(...anchorYs)).toFixed(2),
          ),
        },
        path,
      };
    })
    .sort((left, right) => left.code.localeCompare(right.code));
  if (new Set(regions.map(({ code }) => code)).size !== regions.length) {
    throw new Error("Duplicate region codes are not allowed.");
  }
  return {
    notice: "THIS FILE IS GENERATED. DO NOT EDIT MANUALLY.",
    metadata: config.metadata,
    viewBox: config.viewBox,
    projection: {
      geographic: config.geographic === true,
      minX,
      maxY,
      scale,
      originX,
      originY,
    },
    regions,
  };
}

async function load(url) {
  return JSON.parse(await readFile(url, "utf8"));
}

async function main() {
  const [koreaSource, worldSource] = await Promise.all([
    load(KOREA_INPUT),
    load(WORLD_INPUT),
  ]);
  await Promise.all([
    writeFile(
      KOREA_OUTPUT,
      `${JSON.stringify(generateMap(koreaSource, MAP_CONFIGS.korea))}\n`,
      "utf8",
    ),
    writeFile(
      WORLD_OUTPUT,
      `${JSON.stringify(generateMap(worldSource, MAP_CONFIGS.world))}\n`,
      "utf8",
    ),
  ]);
  console.log("Generated Korea and world map assets.");
}

if (process.argv[1] === fileURLToPath(import.meta.url)) await main();
