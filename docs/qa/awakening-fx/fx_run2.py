import sys;sys.path.insert(0,'/home/claude/mon3')
from fx_run import run
D={
"perch":"the golden trident head thrusts forward leaving a long bright cyan water streak trail and a splash, then fades away completely",
"puffer":"the green shield slams forward creating a green toxic shockwave ring that expands outward and fades away completely",
"crucian":"the golden shield bashes forward creating a bright golden holy shockwave burst that expands outward and fades away completely",
"catfish":"the round shield bashes forward creating a purple lightning shockwave ring that expands outward and fades away completely",
"flounder":"the tower shield slams forward creating a dark blue water shockwave burst that expands outward and fades away completely",
"carp":"the hammer head smashes down creating a big orange fire shockwave with sparks that expands outward and fades away completely",
"loach":"the staff swings creating a green poison arc slash that expands outward and fades away completely"}
for i,(k,d) in enumerate(D.items()):
    run('fx_'+k,f'/home/claude/mon3/fx/{k}_seed.png',d,20262000+i)
print('DONE')
