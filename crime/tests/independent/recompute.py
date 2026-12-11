"""Independent standard-library verification, separate from the R module."""
from pathlib import Path
import csv, gzip, collections, json, math
root=Path(__file__).resolve().parents[2]
with (root/'data/category_mapping.csv').open() as f:
    mapping={r['incident_type']:r for r in csv.DictReader(f)}
with gzip.open(root/'data/raw/berkeley_cases_2026-12-09.csv.gz','rt') as f:
    rows=list(csv.DictReader(f))
cases={}
checks=['Occurred Datetime','Incident Type','ZIP Code','Block Address','City']
for r in rows:
    r={k:(' '.join(v.split()) if isinstance(v,str) else v) for k,v in r.items()}
    key=r['Case Number']
    if key in cases:
        assert all(r[c]==cases[key][c] for c in checks),(key,r,cases[key])
    else:
        cases[key]=r
assert set(r['Incident Type'] for r in cases.values())==set(mapping)
records=[]
for r in cases.values():
    m=mapping[r['Incident Type']]
    records.append(dict(r,year=int(r['Occurred Datetime'][:4]),include=m['include_crime']=='TRUE',spatial=m['include_spatial']=='TRUE',family=m['crime_family'],spatial_group=m['spatial_group']))
schemes={'main':[('2016-2019',2016,2019),('2020-2021',2020,2021),('2022-2025',2022,2025)],'equal':[('2018-2019',2018,2019),('2020-2021',2020,2021),('2022-2023',2022,2023)]}
out={'audit':{'raw_rows':len(rows),'cases':len(cases),'main_all_cases':sum(2016<=r['year']<=2025 for r in records),'main_selected_crimes':sum(2016<=r['year']<=2025 and r['include'] for r in records),'main_selected_spatial':sum(2016<=r['year']<=2025 and r['spatial'] for r in records),'main_spatial_missing_zip':sum(2016<=r['year']<=2025 and r['spatial'] and not r['ZIP Code'] for r in records)},'schemes':{}}
for name,periods in schemes.items():
    result=[]
    for label,start,end in periods:
        subset=[r for r in records if start<=r['year']<=end and r['include']]
        months=(end-start+1)*12
        family=collections.Counter(r['family'] for r in subset)
        types=collections.Counter(r['Incident Type'] for r in subset)
        for t,m in mapping.items():
            if m['include_crime']=='TRUE': types.setdefault(t,0)
        result.append({'period':label,'months':months,'n':len(subset),'monthly_mean':len(subset)/months,'families':{f:{'n':n,'monthly_mean':n/months,'share':n/len(subset)} for f,n in sorted(family.items())},'types':{t:{'n':n,'monthly_mean':n/months,'share':n/len(subset)} for t,n in sorted(types.items())}})
    for p in result:
        p['change_from_baseline_pct']=100*(p['monthly_mean']/result[0]['monthly_mean']-1)
        for f,v in p['families'].items():
            baseline=result[0]['families'][f]
            v['change_from_baseline_pct']=100*(v['monthly_mean']/baseline['monthly_mean']-1)
            v['share_change_from_baseline_pp']=100*(v['share']-baseline['share'])
    out['schemes'][name]=result
spatial=[r for r in records if 2016<=r['year']<=2025 and r['spatial'] and r['ZIP Code']]
zips=sorted({r['ZIP Code'] for r in records if 2016<=r['year']<=2025 and r['ZIP Code']})
base_counts=collections.Counter(r['ZIP Code'] for r in spatial if r['year']<=2019)
ranking=sorted(zips,key=lambda z:(-base_counts[z],z))
top3=ranking[:3];top8=ranking[:8]
out['spatial']={'eligible_zips':zips,'zips_with_spatial_cases':sorted({r['ZIP Code'] for r in spatial}),'top3':top3,'top8':top8,'periods':[]}
for label,start,end in schemes['main']:
    subset=[r for r in spatial if start<=r['year']<=end]
    c=collections.Counter(r['ZIP Code'] for r in subset)
    rank=sorted(zips,key=lambda z:(-c[z],z))
    topn=sum(c[z] for z in top3);core_n=sum(c[z] for z in top8)
    out['spatial']['periods'].append({'period':label,'n':len(subset),'top3_combined_n':topn,'top3_combined_share':topn/len(subset),'top8_n':core_n,'top3_share_top8_denom':topn/core_n,'zips':{z:{'n':c[z],'share':c[z]/len(subset),'rank':rank.index(z)+1} for z in zips}})
(root/'tables/independent_expected.json').write_text(json.dumps(out,indent=2)+'\n')
print('Independent expectations recomputed from raw snapshot.')
