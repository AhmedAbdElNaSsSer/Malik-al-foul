# Design model for the economy curve. All values are design targets, not measured data.
# Currency unit: 1 = value of one basic order in stage 1.
stages = [
 (1,"عربية الفول - street cart, popular alley",15,5,1.35,1.00,1),
 (2,"الكشك - kiosk",35,8,1.35,1.10,3),
 (3,"المحل الصغير - small shop",70,10,1.40,1.25,4),
 (4,"محل الحي - neighbourhood shop + tables",150,12,1.45,1.45,5),
 (5,"المطعم الشعبي - popular restaurant",240,13,1.50,1.70,6),
 (6,"المطعم الكبير - big restaurant, 2 floors",330,14,1.55,2.00,7),
 (7,"فرع وسط البلد - Downtown branch",420,14,1.60,2.40,8),
 (8,"فرع مصر الجديدة - Heliopolis branch",510,15,1.60,2.90,9),
 (9,"فرع المعادي - Maadi branch, modern",600,15,1.65,3.50,10),
 (10,"السلسلة / المقر على النيل - chain HQ, Nile",720,16,1.65,4.20,11),
]
U_SHARE=0.60; PAD_SHARE=0.40
PLAYER_SHARE=0.25   # of upgrade spend: player + tool tracks
PLAYER_TRACKS=4
out=[]
for s,name,T,U,g,k,tiers in stages:
    I=T*60*k                     # stage income
    up=U_SHARE*I
    pads=[PAD_SHARE*I*w/15 for w in (1,2,4,8)]
    Lp=6+s                       # player/tool levels per stage
    ap=PLAYER_SHARE*up/PLAYER_TRACKS*(g-1)/(g**Lp-1)
    Ls=8+s//2                    # station levels per stage
    st_tracks=U-PLAYER_TRACKS
    a=(1-PLAYER_SHARE)*up/st_tracks*(g-1)/(g**Ls-1)
    out.append(dict(s=s,name=name,T=T,U=U,g=g,k=k,tiers=tiers,I=I,pads=pads,Lp=Lp,ap=ap,Ls=Ls,a=a,st=st_tracks))
def f(x): return f"{x:,.0f}" if x>=10 else f"{x:.1f}"
print("| Stage | Area | Target active time | Income rate k (units/s) | Stage income I | Menu tiers | Pad 1 / 2 / 3 / final pad | Player-tool L1 cost | Player-tool top cost (levels) | Station L1 cost | Station top cost (levels) | Cost growth per level g | Next-gen target (prestige) |")
print("|"+"---|"*13)
tot=0
for o in out:
    tot+=o['T']
    p=" / ".join(f(x) for x in o['pads'])
    print(f"| {o['s']} | {o['name']} | {o['T']} min | {o['k']:.2f} | {f(o['I'])} | {o['tiers']} | {p} | {f(o['ap'])} | {f(o['ap']*o['g']**(o['Lp']-1))} ({o['Lp']}) | {f(o['a'])} | {f(o['a']*o['g']**(o['Ls']-1))} ({o['Ls']}) | x{o['g']} | {o['T']/1.35:.0f} min |")
print("total active min",tot,"hours",round(tot/60,1))
# cumulative
c=0
for o in out:
    c+=o['T']; print(o['s'], "cumulative h", round(c/60,1))
