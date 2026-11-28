'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const lakeWQ = require('../lakeWQ.js');

const close = (a, b, tol = 1e-9) => assert.ok(Math.abs(a - b) <= tol, `${a} is not within ${tol} of ${b}`);

test('nd computes the normalised difference', () => {
  close(lakeWQ.nd(0.2, 0.1), 1 / 3);
  close(lakeWQ.nd(0.1, 0.2), -1 / 3);
  assert.ok(Number.isNaN(lakeWQ.nd(0, 0)));
});

test('index formulas match their definitions', () => {
  const green = 0.08, red = 0.05, rededge = 0.07, nir = 0.02, swir = 0.01;
  close(lakeWQ.nd(green, nir), (0.08 - 0.02) / (0.08 + 0.02));     // NDWI
  close(lakeWQ.nd(green, swir), (0.08 - 0.01) / (0.08 + 0.01));    // MNDWI
  close(lakeWQ.nd(rededge, red), (0.07 - 0.05) / (0.07 + 0.05));   // NDCI
  close(lakeWQ.nd(red, green), (0.05 - 0.08) / (0.05 + 0.08));     // NDTI
});

test('Carlson TSI equations at reference points', () => {
  close(lakeWQ.carlsonTsiSecchi(1), 60);
  close(lakeWQ.carlsonTsiSecchi(2), 60 - 14.41 * Math.log(2));
  close(lakeWQ.carlsonTsiChl(1), 30.6);
  close(lakeWQ.carlsonTsiTp(1), 4.15);
  assert.ok(lakeWQ.carlsonTsiSecchi(0.5) > lakeWQ.carlsonTsiSecchi(4));
});

test('trophic classes', () => {
  assert.equal(lakeWQ.trophicClass(35), 'oligotrophic');
  assert.equal(lakeWQ.trophicClass(45), 'mesotrophic');
  assert.equal(lakeWQ.trophicClass(60), 'eutrophic');
  assert.equal(lakeWQ.trophicClass(75), 'hypereutrophic');
});
