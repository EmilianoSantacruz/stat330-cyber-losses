(function () {
  'use strict';
  function describe(row) {
    if (!row || row.n === 0) return { supported: false, warning: 'No incidents in this type and size group. No estimate is shown.' };
    const outside = row.year < row.year_min || row.year > row.year_max;
    return {
      supported: true,
      fit: row.fit, lower: row.lower, upper: row.upper,
      dollars: Math.exp(row.fit), dollarLower: Math.exp(row.lower), dollarUpper: Math.exp(row.upper),
      count: row.n,
      warning: outside ? 'This year is outside the years observed in this group. Treat this estimate with extra care.' :
        (row.n < 5 ? 'This group has fewer than five incidents. Treat this estimate with extra care.' : 'This estimate comes from a small sample. It is not a forecast for an individual incident.')
    };
  }
  if (typeof module !== 'undefined' && module.exports) { module.exports = { describe }; return; }
  const rows = JSON.parse(document.getElementById('prediction-data').textContent);
  const type = document.getElementById('incident-type');
  const size = document.getElementById('institution-size');
  const year = document.getElementById('incident-year');
  const number = x => x.toFixed(3);
  const money = x => '$' + Math.round(x).toLocaleString('en-US');
  function update() {
    const row = rows.find(r => r.type === type.value && r.size === size.value && r.year === Number(year.value));
    const value = describe(row);
    const result = document.getElementById('prediction-result');
    document.getElementById('prediction-warning').textContent = value.warning;
    if (!value.supported) { result.textContent = 'No supported estimate.'; document.getElementById('prediction-chart').hidden = true; return; }
    result.innerHTML = '<p><strong>Predicted log loss:</strong> <span id="log-fit">' + number(value.fit) + '</span></p>' +
      '<p><strong>95% confidence interval:</strong> <span id="log-interval">' + number(value.lower) + ' to ' + number(value.upper) + '</span></p>' +
      '<p><strong>Predicted geometric mean loss:</strong> <span id="dollar-fit">' + money(value.dollars) + '</span> (' + money(value.dollarLower) + ' to ' + money(value.dollarUpper) + ')</p>' +
      '<p><strong>Incidents in this type and size group:</strong> ' + value.count + '. Observed years: ' + row.year_min + ' to ' + row.year_max + '.</p>';
    const low = Math.floor(value.lower - 1), high = Math.ceil(value.upper + 1);
    const x = v => 45 + 510 * (v - low) / (high - low);
    const chart = document.getElementById('prediction-chart'); chart.hidden = false;
    chart.setAttribute('aria-label', 'Predicted natural log loss ' + number(value.fit) + ', with a 95 percent confidence interval from ' + number(value.lower) + ' to ' + number(value.upper) + '. The axis changes with the selected estimate.');
    document.getElementById('interval-line').setAttribute('x1', x(value.lower));
    document.getElementById('interval-line').setAttribute('x2', x(value.upper));
    document.getElementById('estimate-dot').setAttribute('cx', x(value.fit));
    document.getElementById('axis-min').textContent = low;
    document.getElementById('axis-max').textContent = high;
  }
  [type, size, year].forEach(control => control.addEventListener('change', update));
  update();
}());

