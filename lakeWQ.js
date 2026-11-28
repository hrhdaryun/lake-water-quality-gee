/**
 * lakeWQ: lake water-quality indicators from Sentinel-2 and Landsat 8/9 in
 * Google Earth Engine.
 *
 * Usage in the Code Editor (after pushing this repository to your Earth Engine
 * code repository):
 *
 *   var lakeWQ = require('users/23hamidrh/lake-water-quality-gee:gee/lakeWQ');
 *
 * Pure numeric helpers (nd, carlsonTsi*, trophicClass) work outside Earth
 * Engine too, which is how the unit tests in gee/test run under Node.js.
 *
 * Indices (reflectance, 0-1):
 *   NDWI  = (Green - NIR) / (Green + NIR)        McFeeters (1996)
 *   MNDWI = (Green - SWIR1) / (Green + SWIR1)    Xu (2006)
 *   NDCI  = (RedEdge1 - Red) / (RedEdge1 + Red)  Mishra and Mishra (2012), Sentinel-2 only
 *   NDTI  = (Red - Green) / (Red + Green)        Lacaux et al. (2007)
 *
 * Index values are proxies. Converting them to chlorophyll-a, turbidity or
 * Secchi depth needs a calibration with in-situ data for the lake.
 */

// ---------------------------------------------------------------- numeric helpers

/** Normalised difference (a - b) / (a + b); NaN when a + b is 0. */
function nd(a, b) {
  var sum = a + b;
  return sum === 0 ? NaN : (a - b) / sum;
}

/** Carlson (1977) trophic state index from Secchi depth in metres. */
function carlsonTsiSecchi(secchiM) {
  return 60 - 14.41 * Math.log(secchiM);
}

/** Carlson (1977) trophic state index from chlorophyll-a in ug/L. */
function carlsonTsiChl(chlUgL) {
  return 9.81 * Math.log(chlUgL) + 30.6;
}

/** Carlson (1977) trophic state index from total phosphorus in ug/L. */
function carlsonTsiTp(tpUgL) {
  return 14.42 * Math.log(tpUgL) + 4.15;
}

/** Trophic class from a Carlson TSI value. */
function trophicClass(tsi) {
  if (tsi < 40) return 'oligotrophic';
  if (tsi < 50) return 'mesotrophic';
  if (tsi < 70) return 'eutrophic';
  return 'hypereutrophic';
}

// ---------------------------------------------------------------- Earth Engine helpers

var S2_BANDS = ['B3', 'B4', 'B5', 'B8', 'B11'];
var S2_NAMES = ['green', 'red', 'rededge1', 'nir', 'swir1'];
var LS_BANDS = ['SR_B3', 'SR_B4', 'SR_B5', 'SR_B6'];
var LS_NAMES = ['green', 'red', 'nir', 'swir1'];

/** Shrink the lake polygon to avoid mixed shoreline pixels. */
function shrinkRegion(region, shoreBufferM) {
  return shoreBufferM > 0 ? region.buffer(-shoreBufferM) : region;
}

/** Add NDWI, MNDWI, NDTI and (when red edge is present) NDCI bands. */
function addIndices(image) {
  var bands = image.bandNames();
  var out = image
    .addBands(image.normalizedDifference(['green', 'nir']).rename('NDWI'))
    .addBands(image.normalizedDifference(['green', 'swir1']).rename('MNDWI'))
    .addBands(image.normalizedDifference(['red', 'green']).rename('NDTI'));
  var hasRedEdge = bands.contains('rededge1');
  return ee.Image(ee.Algorithms.If(
    hasRedEdge,
    out.addBands(image.normalizedDifference(['rededge1', 'red']).rename('NDCI')),
    out));
}

/** Water mask from MNDWI (> threshold). */
function mndwiWaterMask(image, threshold) {
  return image.select('MNDWI').gt(threshold);
}

/**
 * Sentinel-2 surface reflectance collection for a lake, cloud-masked with the
 * scene classification layer and restricted to water pixels.
 *
 * @param {ee.Geometry} region Lake polygon.
 * @param {string} start Start date, 'YYYY-MM-DD'.
 * @param {string} end End date (exclusive), 'YYYY-MM-DD'.
 * @param {Object=} opts maxCloudPct (default 30), shoreBufferM (default 30),
 *   mndwiThreshold (default 0).
 * @return {ee.ImageCollection} Bands green, red, rededge1, nir, swir1 as
 *   reflectance plus NDWI, MNDWI, NDTI and NDCI.
 */
function sentinel2(region, start, end, opts) {
  opts = opts || {};
  var maxCloud = opts.maxCloudPct === undefined ? 30 : opts.maxCloudPct;
  var shore = opts.shoreBufferM === undefined ? 30 : opts.shoreBufferM;
  var threshold = opts.mndwiThreshold === undefined ? 0 : opts.mndwiThreshold;
  var lake = shrinkRegion(region, shore);

  return ee.ImageCollection('COPERNICUS/S2_SR_HARMONIZED')
    .filterBounds(lake)
    .filterDate(start, end)
    .filter(ee.Filter.lt('CLOUDY_PIXEL_PERCENTAGE', maxCloud))
    .map(function (img) {
      var scl = img.select('SCL');
      var clear = scl.neq(3).and(scl.neq(8)).and(scl.neq(9)).and(scl.neq(10)).and(scl.neq(11));
      var refl = img.select(S2_BANDS, S2_NAMES).divide(10000);
      var withIdx = addIndices(refl);
      var water = mndwiWaterMask(withIdx, threshold);
      return withIdx
        .updateMask(clear.and(water))
        .clip(lake)
        .copyProperties(img, ['system:time_start'])
        .set('sensor', 'S2');
    });
}

/**
 * Landsat 8 and 9 Collection 2 Level 2 collection for a lake, cloud-masked
 * with QA_PIXEL and restricted to water pixels. No red-edge band, so no NDCI.
 *
 * @param {ee.Geometry} region Lake polygon.
 * @param {string} start Start date.
 * @param {string} end End date (exclusive).
 * @param {Object=} opts maxCloudPct (default 30), shoreBufferM (default 60),
 *   mndwiThreshold (default 0).
 * @return {ee.ImageCollection}
 */
function landsat(region, start, end, opts) {
  opts = opts || {};
  var maxCloud = opts.maxCloudPct === undefined ? 30 : opts.maxCloudPct;
  var shore = opts.shoreBufferM === undefined ? 60 : opts.shoreBufferM;
  var threshold = opts.mndwiThreshold === undefined ? 0 : opts.mndwiThreshold;
  var lake = shrinkRegion(region, shore);

  var merged = ee.ImageCollection('LANDSAT/LC08/C02/T1_L2')
    .merge(ee.ImageCollection('LANDSAT/LC09/C02/T1_L2'))
    .filterBounds(lake)
    .filterDate(start, end)
    .filter(ee.Filter.lt('CLOUD_COVER', maxCloud));

  return merged.map(function (img) {
    var qa = img.select('QA_PIXEL');
    // Bits: 1 dilated cloud, 2 cirrus, 3 cloud, 4 cloud shadow, 5 snow.
    var clear = qa.bitwiseAnd(1 << 1).eq(0)
      .and(qa.bitwiseAnd(1 << 2).eq(0))
      .and(qa.bitwiseAnd(1 << 3).eq(0))
      .and(qa.bitwiseAnd(1 << 4).eq(0))
      .and(qa.bitwiseAnd(1 << 5).eq(0));
    var refl = img.select(LS_BANDS, LS_NAMES).multiply(0.0000275).add(-0.2);
    var withIdx = addIndices(refl);
    var water = mndwiWaterMask(withIdx, threshold);
    return withIdx
      .updateMask(clear.and(water))
      .clip(lake)
      .copyProperties(img, ['system:time_start'])
      .set('sensor', 'Landsat');
  });
}

/**
 * Per-image regional statistics as a FeatureCollection without geometry.
 * Images with no valid water pixels are dropped.
 *
 * @param {ee.ImageCollection} collection Output of sentinel2() or landsat().
 * @param {ee.Geometry} region Lake polygon (the same one passed to the collection builder).
 * @param {Array<string>=} bands Bands to summarise (default NDWI, MNDWI, NDTI).
 * @param {number=} scale Pixel size in metres (default 30).
 * @param {ee.Reducer=} reducer Default: median, with a pixel count added.
 * @return {ee.FeatureCollection} Properties: date, sensor, n_pixels and one per band.
 */
function timeSeries(collection, region, bands, scale, reducer) {
  bands = bands || ['NDWI', 'MNDWI', 'NDTI'];
  scale = scale || 30;
  reducer = reducer || ee.Reducer.median().combine({
    reducer2: ee.Reducer.count(), sharedInputs: true});
  var countName = bands[0] + '_count';

  var fc = collection.map(function (img) {
    var stats = img.select(bands).reduceRegion({
      reducer: reducer, geometry: region, scale: scale, maxPixels: 1e9, bestEffort: true});
    var props = ee.Dictionary({
      date: ee.Date(img.get('system:time_start')).format('YYYY-MM-dd'),
      sensor: img.get('sensor'),
      n_pixels: stats.get(countName)
    });
    bands.forEach(function (b) {
      props = props.set(b, stats.get(b + '_median'));
    });
    return ee.Feature(null, props);
  });
  return fc.filter(ee.Filter.notNull(['n_pixels'].concat(bands)));
}

/**
 * Monthly median composites, one image per month with at least one scene.
 *
 * @param {ee.ImageCollection} collection Output of sentinel2() or landsat().
 * @param {string} start Start date, 'YYYY-MM-DD'.
 * @param {string} end End date (exclusive).
 * @return {ee.ImageCollection}
 */
function monthlyComposites(collection, start, end) {
  var first = ee.Date(start);
  var months = ee.List.sequence(0, ee.Date(end).difference(first, 'month').subtract(1));
  var images = months.map(function (m) {
    var from = first.advance(ee.Number(m), 'month');
    var subset = collection.filterDate(from, from.advance(1, 'month'));
    return ee.Algorithms.If(
      subset.size().gt(0),
      subset.median().set('system:time_start', from.millis()).set('n_scenes', subset.size()),
      null);
  }, true);
  return ee.ImageCollection.fromImages(images.removeAll([null]));
}

/** Export a time-series FeatureCollection to Google Drive as CSV. */
function exportToDrive(featureCollection, description, folder) {
  Export.table.toDrive({
    collection: featureCollection,
    description: description,
    folder: folder || 'lake-water-quality-gee',
    fileFormat: 'CSV'
  });
}

exports.nd = nd;
exports.carlsonTsiSecchi = carlsonTsiSecchi;
exports.carlsonTsiChl = carlsonTsiChl;
exports.carlsonTsiTp = carlsonTsiTp;
exports.trophicClass = trophicClass;
exports.addIndices = addIndices;
exports.sentinel2 = sentinel2;
exports.landsat = landsat;
exports.timeSeries = timeSeries;
exports.monthlyComposites = monthlyComposites;
exports.exportToDrive = exportToDrive;
