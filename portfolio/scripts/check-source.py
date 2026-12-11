"""Optional original-source check. Run from portfolio/: python scripts/check-source.py"""
import csv
import argparse
import io
import json
import urllib.request
import zipfile
from pathlib import Path

project = Path(__file__).resolve().parents[1]
commit = 'f6f98c00f66ab35f5b49977a5852ce94a5bb31d1'
url = 'https://codeload.github.com/vz-risk/VCDB/zip/' + commit
parser = argparse.ArgumentParser()
parser.add_argument('--archive', help='Optional local copy of the pinned VCDB ZIP')
args = parser.parse_args()
if args.archive:
    archive = zipfile.ZipFile(args.archive)
else:
    with urllib.request.urlopen(url) as response:
        archive = zipfile.ZipFile(io.BytesIO(response.read()))
records = {}
for path in archive.namelist():
    if '/validated/' in path and path.endswith('.json'):
        item = json.loads(archive.read(path))
        records[item.get('incident_id', '').lower()] = (path, item)
snapshot = list(csv.DictReader((project / 'data/vcdb-loss-snapshot.csv').open(encoding='utf-8-sig')))
mapping = {r['incident_id']: r for r in csv.DictReader((project / 'data/institution-source.csv').open(encoding='utf-8-sig'))}
for row in snapshot:
    path, original = records[row['incident_id'].lower()]
    assert float(row['loss_amount']) == float(original['impact']['overall_amount'])
    currency = '' if row['currency'] == 'NA' else row['currency']
    assert currency == original['impact'].get('iso_currency_code', '')
    assert int(row['year']) == int(original['timeline']['incident']['year'])
    size = row['employee_count']
    original_size = original['victim'].get('employee_count', 'Unknown')
    assert size == original_size or (size == 'NA' and original_size == 'Unknown')
    for action in ['hacking', 'malware', 'misuse', 'social', 'physical', 'error']:
        assert int(row[action]) == int(action in original.get('action', {}))
    assert mapping[row['incident_id']]['institution_source'] == original['victim'].get('victim_id', 'Unknown')
    assert mapping[row['incident_id']]['source_file'] == path.split('/data/', 1)[1]
result = {'status': 'PASS', 'snapshot_records_checked': len(snapshot), 'source_commit': commit,
          'fields_checked': ['loss_amount', 'currency', 'year', 'employee_count', 'six_action_flags', 'institution', 'source_filename']}
(project / 'results/source-verification.json').write_text(json.dumps(result, indent=2) + '\n', encoding='utf-8')
print(result)
