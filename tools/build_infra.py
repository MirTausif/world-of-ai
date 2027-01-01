"""assets/data/infra.json. Usage: build_infra.py <infra-rules dir> <tasks2-7 dir>"""
import json,sys
R,T=sys.argv[1:3]
L=lambda p:json.load(open(p,encoding='utf-8'))
out={'countries':{},'pue':{},'restrictions':{}}
C=lambda i:out['countries'].setdefault(i,{})
v=lambda f:f['value'] if isinstance(f,dict) and isinstance(f.get('value'),(int,float)) else None
for r in L(T+'/startup-costs.json'):
    C(r['iso3']).update(reg=v(r['registration_cost_usd']),rent=v(r['office_rent_usd_sqm_month']),kwh=v(r['industrial_electricity_usd_kwh_2022']))
for r in L(R+'/datacenter-costs.json'):
    if v(r['cost_usd_per_mw']): C(r['iso3']).setdefault('mw',{})[str(r['year'])]=v(r['cost_usd_per_mw'])
    if v(r['build_time_months']): C(r['iso3'])['months']=v(r['build_time_months'])
for r in L(R+'/investment-rules.json'):
    yes=[k for k in ('government_approval','data_localization') if str(r[k].get('value','')).lower().startswith('yes')]
    if yes: C(r['iso3'])['approval']=True
for r in L(R+'/gpu-hardware.json')['pue']:
    if r['scope']=='Uptime global average': out['pue'][str(r['year'])]=v(r['average_pue'])
for r in L(R+'/ai-restrictions.json'):
    if r['date'][:2]=='20': out['restrictions'].setdefault(r['iso3'],[]).append(r['date'])
json.dump(out,open('assets/data/infra.json','w'),separators=(',',':'))
print(len(out['countries']),out['pue'],sum('approval' in c for c in out['countries'].values()))
