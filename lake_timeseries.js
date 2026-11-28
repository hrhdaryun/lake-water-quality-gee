// Example: water-quality index time series for one lake.
// Replace the geometry with your lake polygon (draw one or load a FeatureCollection asset).

var lakeWQ = require('users/23hamidrh/lake-water-quality-gee:gee/lakeWQ');

var lake = ee.Geometry.Rectangle([45.20, 37.60, 45.40, 37.80]); // placeholder box: replace
var start = '2023-01-01';
var end = '2025-01-01';

var s2 = lakeWQ.sentinel2(lake, start, end, {maxCloudPct: 30, shoreBufferM: 30});
print('Sentinel-2 scenes with water pixels:', s2.size());

// Map: median NDCI composite (chlorophyll proxy) and median NDTI (turbidity proxy)
Map.centerObject(lake, 10);
Map.addLayer(s2.select('NDCI').median(), {min: -0.1, max: 0.3, palette: ['0b3d91', '2ca25f', 'ffeb3b', 'd73027']}, 'NDCI');
Map.addLayer(s2.select('NDTI').median(), {min: -0.2, max: 0.2, palette: ['0b3d91', 'ffffff', '8c510a']}, 'NDTI');

// Per-image statistics
var ts = lakeWQ.timeSeries(s2, lake, ['NDWI', 'MNDWI', 'NDTI', 'NDCI'], 20);
print(ui.Chart.feature.byFeature(ts, 'date', ['NDCI', 'NDTI']).setChartType('LineChart'));

// Export for the R package (lakewqgee::lwq_read_gee_csv)
lakeWQ.exportToDrive(ts, 'lake_wq_timeseries_s2');
