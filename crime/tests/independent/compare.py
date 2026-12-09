"""Compare R-generated summaries with independently computed Python expectations."""
from pathlib import Path
import csv, json, math
root=Path(__file__).resolve().parents[2]/'tables'
expected=json.loads((root/'independent_expected.json').read_text())
checked=[]
def read(name):
    p=root/name
    if not p.exists(): raise FileNotFoundError(p)
    with p.open() as f: return list(csv.DictReader(f))
def check(a,b,key):
    if isinstance(b,(float,int)):
        if not math.isclose(float(a),b,rel_tol=1e-10,abs_tol=1e-10): raise AssertionError((key,a,b))
    elif a!=b: raise AssertionError((key,a,b))
    checked.append(key)
for name,field in [('period_total.csv',None),('period_family.csv','families'),('period_incident_type.csv','types')]:
    rows=read(name)
    expect={(p['period'],cat):dict(s,months=p['months']) for p in expected['schemes']['main'] for cat,s in (p[field].items() if field else [('All selected crime',dict(n=p['n'],monthly_mean=p['monthly_mean'],share=1))])}
    assert set((r['period'],r['category']) for r in rows)==set(expect)
    for r in rows:
        e=expect[(r['period'],r['category'])]
        for k in ['n','months','monthly_mean','share']:check(r[k],e[k],(name,r['period'],r['category'],k))
rows=read('temporal_sensitivity.csv')
expect={}
for scheme,periods in expected['schemes'].items():
    for position,p in enumerate(periods,1):
        for cat,s in [('All selected crime',p),*p['families'].items()]:
            expect[(scheme,p['period'],cat)]=dict(s,period_position=position)
assert set((r['scheme'],r['period'],r['category']) for r in rows)==set(expect)
for r in rows:
    e=expect[(r['scheme'],r['period'],r['category'])]
    for k in ['n','monthly_mean','change_from_baseline_pct','period_position']:check(r[k],e[k],('sensitivity',r['scheme'],r['period'],r['category'],k))
rows=read('zip_period.csv')
expect={(p['period'],z):v for p in expected['spatial']['periods'] for z,v in p['zips'].items()}
assert set((r['period'],r['zip']) for r in rows)==set(expect)
for r in rows:
    e=expect[(r['period'],r['zip'])]
    for k in ['n','share','rank']:check(r[k],e[k],('zip',r['period'],r['zip'],k))
period_lookup={p['period']:p for p in expected['spatial']['periods']}
for r in read('baseline_hotspots.csv'):
    assert r['zip'] in expected['spatial']['top3']
    e=period_lookup[r['period']]['zips'][r['zip']]
    for k in ['n','share','rank']:check(r[k],e[k],('baseline',r['period'],r['zip'],k))
for r in read('baseline_hotspot_combined.csv'):
    e=period_lookup[r['period']]
    for k,v in [('n',e['top3_combined_n']),('denominator_cases',e['n']),('share',e['top3_combined_share'])]:check(r[k],v,('combined',r['period'],k))
    assert r['baseline_zips'].split(';')==expected['spatial']['top3']
for r in read('spatial_sensitivity.csv'):
    e=period_lookup[r['period']]
    core=r['scope']=='baseline_top8_zips'
    denom=e['top8_n'] if core else e['n']
    sh=e['top3_share_top8_denom'] if core else e['top3_combined_share']
    for k,v in [('baseline_top3_cases',e['top3_combined_n']),('denominator_cases',denom),('baseline_top3_share',sh),('excluded_cases',e['n']-denom),('excluded_share',(e['n']-denom)/e['n']),('share_difference_pp',100*(sh-e['top3_combined_share']))]:check(r[k],v,('spatial_sensitivity',r['scope'],r['period'],k))
# Independent yearly and spatial-type aggregation from the raw snapshot.
import gzip, collections
module=root.parent
mapping={r['incident_type']:r for r in csv.DictReader((module/'data/category_mapping.csv').open())}
with gzip.open(module/'data/raw/berkeley_cases_2026-12-09.csv.gz','rt') as f:
    cases={r['Case Number']:r for r in csv.DictReader(f)}
spatial=[r for r in cases.values() if mapping[r['Incident Type']]['include_spatial']=='TRUE' and 2016<=int(r['Occurred Datetime'][:4])<=2025 and r['ZIP Code']]
year_counts=collections.Counter((int(r['Occurred Datetime'][:4]),r['ZIP Code']) for r in spatial)
year_totals=collections.Counter(int(r['Occurred Datetime'][:4]) for r in spatial)
for r in read('zip_year.csv'):
    n=year_counts[(int(r['year']),r['zip'])];denom=year_totals[int(r['year'])]
    for k,v in [('n',n),('denominator_cases',denom),('share',n/denom)]:check(r[k],v,('zip_year',r['year'],r['zip'],k))
def period_of(year):
    return '2016-2019' if year<=2019 else '2020-2021' if year<=2021 else '2022-2025'
group_counts=collections.Counter((period_of(int(r['Occurred Datetime'][:4])),mapping[r['Incident Type']]['spatial_group'],r['ZIP Code']) for r in spatial)
group_totals=collections.Counter((period_of(int(r['Occurred Datetime'][:4])),mapping[r['Incident Type']]['spatial_group']) for r in spatial)
for r in read('zip_by_type.csv'):
    key=(r['period'],r['spatial_group']);n=group_counts[(*key,r['zip'])];denom=group_totals[key]
    ranking=sorted(expected['spatial']['eligible_zips'],key=lambda z:(-group_counts[(*key,z)],z))
    for k,v in [('n',n),('share',n/denom),('rank',ranking.index(r['zip'])+1)]:check(r[k],v,('zip_by_type',*key,r['zip'],k))
result={'status':'PASS','checked_numeric_cells':len(checked),'files':['period_total.csv','period_family.csv','period_incident_type.csv','temporal_sensitivity.csv','zip_period.csv','baseline_hotspots.csv','baseline_hotspot_combined.csv','spatial_sensitivity.csv','zip_year.csv','zip_by_type.csv'],'tolerance':1e-10}
(root/'independent_verification.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(result))
