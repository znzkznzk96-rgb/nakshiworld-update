import json
R=['sp6_17','sp6_31','few_17','few_31','plain_17']
D={r:[json.loads(l) for l in open(f'r_{r}.jsonl')] for r in R}
ks=[]
for r in R:
    for x in D[r]:
        if 'mark' in x and x['mark'] not in ks and '번들' not in x['mark']:ks.append(x['mark'])
print('일차/누적시간'.ljust(18),*[r.rjust(10) for r in R])
for k in ks:
    print(k.ljust(18),*[(lambda v:(f"{v['day']}일{v['h']:.0f}h" if v else '-').rjust(10))(next((x for x in D[r] if x.get('mark')==k),None)) for r in R])
def f(n):return f'{n/1e6:.2f}M' if abs(n)>=1e6 else f'{n/1e3:.0f}K'
for r in ['sp6_17','few_17']:
    print('\n==',r);p=None
    for x in D[r]:
        if 'attempts' not in x:continue
        if x['day'] in (1,2,3,4,5,6,8,10,12,15,20,25,30,35,40):
            q=p or {'day':0,'inc':dict.fromkeys(x['inc'],0),'pin':dict.fromkeys(x['pin'],0),'caught':0,'owner':[0,0],'exp':[0]*4,'pouch':[0,0]}
            dd=x['day']-q['day'];print(f"D{x['day']} 터{x['region']} 보유{f(x['gold'])} 하루수입",{k:f((x['inc'][k]-q['inc'][k])/dd) for k in x['inc']},'진주/일',{k:round((x['pin'][k]-q['pin'][k])/dd,1) for k in x['pin']},'보유진주',x['pearl'],f"포획/일{(x['caught']-q['caught'])/dd:.0f} 주인{x['owner']} 주머니{x['pouch']} 탐험{x['exp'][0]}방 런/일{(x['exp'][1]-q['exp'][1])/dd:.0f}",x['team'],'도감',x['dex'],'시설',x['lv'],x['rod'],'뽑',x['pulls']);p=x
    print('지출',{k:f(v) for k,v in x['out'].items()},x['pout'])
