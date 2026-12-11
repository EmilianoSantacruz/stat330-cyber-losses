// Run from portfolio/: node scripts/verify-widget.cjs
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { describe } = require('./prediction-widget.js');
const rows = JSON.parse(fs.readFileSync('results/prediction-grid.json', 'utf8'));
let supported = 0, suppressed = 0;
for (const row of rows) {
  const display = describe(row);
  if (row.n === 0) {
    assert.equal(display.supported, false); suppressed++;
  } else {
    assert.equal(display.fit, row.fit);
    assert.equal(display.lower, row.lower);
    assert.equal(display.upper, row.upper);
    assert.ok(Math.abs(Math.log(display.dollars) - row.fit) < 1e-12);
    assert.ok(Math.abs(Math.log(display.dollarLower) - row.lower) < 1e-12);
    assert.ok(Math.abs(Math.log(display.dollarUpper) - row.upper) < 1e-12);
    assert.ok(display.warning.length > 0);
    supported++;
  }
}
const result = { rows_checked: rows.length, supported, suppressed, status: 'PASS' };
fs.writeFileSync('results/widget-verification.json', JSON.stringify(result, null, 2) + '\n');
console.log(result);
