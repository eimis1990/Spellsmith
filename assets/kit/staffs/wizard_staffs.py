"""Five independent staff assemblies from the owner's front elevation."""
from math import cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy
from mathutils import Vector

from staff_finishes import staff_materials
from staff_shapes import FRAMES, Staff
from staff_studio import showcase


def curve(points, samples=8):
    """Sample connected cubic Beziers. Retain the silhouette's corner between spans."""
    result = []
    for j in range(0,len(points)-1,3):
        a,b,c,d = [Vector(v) for v in points[j:j+4]]
        for k in range(samples):
            t = k/samples
            result.append(tuple((1-t)**3*a + 3*(1-t)**2*t*b + 3*(1-t)*t*t*c + t**3*d))
    return result + [points[-1]]


def pair_strips(w, name, outer, inner, depth, material, offset=0):
    w.strip(name+" • left", outer, inner, depth, material, offset)
    def reflect(path):
        return [(2*w.center-x,y) for x,y in path]
    w.strip(name+" • right", reflect(outer), reflect(inner), depth, material, offset)


def crook(w):
    # Section bisectors miter the abrupt changes of direction without crossing the grain.
    path = [(173,814,16),(172,713,16),(172,466,16),(172,395,19),(183,354,22),
            (164,329,21),(120,300,23),(102,251,23),(137,189,22),(201,175,20),
            (243,221,19),(227,267,15),(207,285,1.8)]
    sections, distance = [], [0]
    for j, (x,y,r) in enumerate(path):
        prev = Vector(path[max(0,j-1)][:2])
        cur = Vector((x,y))
        nxt = Vector(path[min(len(path)-1,j+1)][:2])
        incoming = (cur-prev).normalized() if j else (nxt-cur).normalized()
        outgoing = (nxt-cur).normalized() if j<len(path)-1 else incoming
        tangent = (incoming+outgoing).normalized()
        miter = min(1.45, 1/max(.4,tangent.dot(outgoing)))
        row = []
        for i in range(8):
            a = tau*i/8 + .17
            radial = r*cos(a)*miter
            row.append((x-tangent.y*radial, y+tangent.x*radial, .9*r*sin(a)))
        sections.append(row)
        if j:
            distance.append(distance[-1]+(cur-prev).length/167)
    w.rings("Carved walnut crook", sections, ["wood"], vertical=distance)
    w.helix("Lower saddle binding", 172, 724, 673, 17.4, 2.15, 20, "hide", True)
    w.helix("Upper saddle binding", 172, 451, 399, 20.7, 2.55, 20, "hide", True)
    w.spindle("Leather end cap",173,[(835,13),(831,20),(822,26),(804,26),(797,18)],"hide",8)
    w.crystal("Suspended diamond",178,257,50,78,spin=True)


def shaft(w, x, top, bottom, radius=20):
    w.spindle("Octagonal violet shaft", x, [(bottom,radius*.98),(top,radius)], "lacquer", 8)


def twin_horns(w):
    x=458
    shaft(w,x,419,703,21)
    w.spindle("Plum throat",x,[(399,20),(381,22),(355,30),(326,56),(312,27)],"plum",8,depth_scale=.41)
    outer=[(451,328),(405,313),(372,302),(340,247),(352,194),(373,161),(408,140),(424,133)]
    inner=[(463,304),(431,292),(404,273),(389,234),(391,196),(401,168),(417,142),(424.8,134)]
    pair_strips(w,"Smoked silver horn",outer,inner,18,"silver")
    w.lozenge("Gold keystone",x,324,33,42,44,19,"gold",24)
    w.cuff("Throat ferrule",x,404,32,28)
    w.cuff("Ferrule foot",x,425,24,17)
    w.spindle("Pommel socket",x,[(759,25),(741,24),(707,21)],"plum",8)
    w.cuff("Pommel ferrule",x,697,30,31)
    w.bezel("Pommel",x,770,38,33,60,21,opening=.50,opening_vertical=(.54,.73))
    w.crystal("Suspended diamond",x,224,74,108,spin=True)


def sunwheel(w):
    x=774
    shaft(w,x,415,707,20)
    w.helix("Winding gold ribbon",x,605,423,28,1.80,21,"gold")
    w.cuff("Winding terminal",x,427,25,18)
    w.spindle("Plum crown socket",x,[(428,19),(392,25),(352,35),(318,44)],"plum",8,depth_scale=.45)
    outer=[(769,375),(743,360),(722,334),(691,326),(673,338),(663,317),(682,285)]
    inner=[(780,349),(753,323),(735,303),(711,295),(691,290),(683,285),(682.7,284)]
    pair_strips(w,"Smoked silver shoulder",outer,inner,14,"silver",-3)
    w.annulus("Solar wheel",x,230,101,80,14,"gold")
    for sign,label in [(-1,"left"),(1,"right")]:
        w.plate("Crown ray • "+label, [(x+sign*64,149),(x+sign*102,131),
                (x+sign*83,178)],(x+sign*82,151),10,"gold",-2)
        w.bezel("Compass eye • "+label,x+sign*96,230,47,29,30,15,4,opening=.54)
    w.bezel("Zenith eye",x,131,33,61,44,15,5,opening=.53)
    w.lozenge("Wheel keystone",x,313,27,21,37,17,"gold",13)
    w.bezel("Throat",x,382,40,52,55,17,17,opening=.53)
    w.cuff("Pommel ferrule",x,707,26,26)
    w.bezel("Pommel",x,761,48,53,76,23,opening=.51,opening_vertical=(.62,.57))
    w.crystal("Suspended diamond",x,233,90,110,spin=True)


def lunar(w):
    x=1113
    shaft(w,x,452,708,20)
    w.spindle("Plum throat",x,[(448,22),(425,24),(390,35),(361,49),
                             (340,66),(329,49)],"plum",8,depth_scale=.34)
    outer=[(1106,342),(1070,328),(1018,309),(978,353),(992,383)]
    inner=[(1087,378),(1064,360),(1025,340),(1003,358),(1014,383)]
    pair_strips(w,"Pendant bracket",outer,inner,12,"gold",-2)
    for dx in (-103,103):
        w.cuff("Pendant cap "+str(dx),x+dx,392,20,19)
        w.crystal("Pendant diamond "+str(dx),x+dx,435,55,70,"drop")
    outer=curve([(1039,146),(1112,80),(1222,136),(1225,223),
                 (1228,326),(1140,367),(1069,337),
                 (1035,323),(1012,294),(1001,262)])
    inner=curve([(1040,147),(1092,145),(1145,166),(1147,223),
                 (1149,270),(1110,303),(1068,299),
                 (1037,297),(1014,278),(1002,262)])
    w.strip("Carved plum crescent",outer,inner,18,"violet")
    outer=curve([(1083,132),(1149,112),(1203,169),(1201,226),
                 (1200,280),(1154,329),(1084,307)])
    inner=curve([(1084,133),(1133,144),(1174,177),(1174,226),
                 (1172,268),(1139,301),(1085,308)])
    w.strip("Inlaid gold crescent",outer,inner,7,"gold",16)
    w.strip("Reverse gold crescent",outer,inner,7,"gold",-16)
    w.bezel("Throat",x,358,40,50,56,20,25,opening=.53)
    w.cuff("Throat ferrule",x,448,31,30)
    w.cuff("Ferrule foot",x,465,24,15)
    w.cuff("Shaft band",x,593,26,30)
    w.cuff("Pommel ferrule",x,708,30,28)
    w.bezel("Pommel",x,752,50,41,82,22,material="plum",opening=.59,opening_vertical=(.99,.66))
    for sign,side in [(-1,"L"),(1,"R")]:
        w.plate("Pommel gold wing "+side,[(x+sign*31,732),(x+sign*45,734),(x+sign*53,751),
                (x+sign*39,770),(x+sign*18,765)],(x+sign*36,752),12,"gold",6)
    w.crystal("Suspended rose diamond",1090,226,101,101,"rose",spin=True)
    for label,px,py,ww,hh,lean in [
        ("west",977,202,39,55,-78),("northwest",1011,120,54,78,-44),
        ("north",1111,70,65,91,0),("northeast",1216,110,54,80,43),("east",1258,202,38,55,79)]:
        w.crystal("Floating shard • "+label,px,py,ww,hh,"shard",lean,spin=True)


def equatorial_ring(w):
    # Circular band in 3D. Tilt around the sightline and pitch toward the viewer.
    a=33*pi/180
    c=.40
    u=Vector((cos(a),-sin(a),0))
    v=Vector((sin(a)*c,cos(a)*c,sqrt(1-c*c)))
    normal=u.cross(v)
    section=[(95,-3),(95,2),(93,5),(82,5),(79,2),(79,-2),(81,-5),(93,-5)]
    points=[]
    for i in range(64):
        t=tau*i/64
        radial=cos(t)*u+sin(t)*v
        for r,d in section:
            points.append(tuple(Vector((1523,221,0))+r*radial+d*normal))
    n=len(section)
    faces=[(i*n+j, i*n+(j+1)%n, ((i+1)%64)*n+(j+1)%n, ((i+1)%64)*n+j)
           for i in range(64) for j in range(n)]
    w.solid("Tilted gold equator",points,faces,["gold"])


def astral(w):
    x=1523
    shaft(w,x,460,705,23)
    w.spindle("Fluted plum neck",x,[(457,23),(411,27),(378,41),(345,63),(323,52)],"plum",8,depth_scale=.34)
    # The upper ray, side rays and downturned gold claws sit proud of the circular frame.
    w.annulus("Plum undergallery",x,222,140,105,19,"plum",offset=-6)
    w.annulus("Gold astrolabe rim",x,222,137,112,19,"gold",offset=3)
    rim_tiles = [(13,35),(38,70),(75,103),(106,127),(130,150),(153,166),(195,250),(290,345)]
    for start, end in rim_tiles:
        w.annulus(f"Violet rim tile {start}",x,222,157,133,14,"violet",start,end,-5)
    outer=[(1336,303),(1334,282),(1371,243),(1394,270),(1437,305),(1482,323),(1511,354),(1518,382)]
    inner=[(1337,303),(1353,292),(1371,362),(1406,359),(1444,373),(1474,402),(1503,429),(1519,384)]
    pair_strips(w,"Pierced violet shoulder",outer,inner,18,"violet",-2)
    outer=curve([(1387,326),(1435,286),(1478,328),(1482,382),
                 (1485,406),(1467,432),(1458,445)])
    inner=curve([(1388,327),(1429,329),(1456,348),(1460,384),
                 (1462,405),(1459,430),(1457,444)])
    pair_strips(w,"Gold talon",outer,inner,11,"gold",15)
    for sign,label in [(-1,"west"),(1,"east")]:
        w.crystal("Set shoulder diamond • "+label,x+sign*136,102,58,98,"shard",sign*44,-8)
        w.plate("Gold compass ray • "+label,[(x+sign*79,219),(x+sign*119,182),
                (x+sign*218,219),(x+sign*120,256)],(x+sign*123,219),28,"gold",14)
    w.lozenge("Gold north ray",x,101,38,82,50,27,"gold",12)
    w.bezel("Throat",x,351,46,57,65,24,26,opening=.56)
    w.cuff("Throat ferrule",x,461,35,31)
    w.lozenge("Collar gold drop",x,478,26,20,24,17,"gold",6)
    for d in (-21,21):
        w.strip("Longitudinal gold fillet",[(x-4,478),(x-4,695)],[(x+4,478),(x+4,695)],
                1.8,"gold",d)
    w.chevron("Violet shaft collar",x,494,28,30,"violet")
    w.chevron("Gold shaft collar",x,581,28,21,"gold")
    w.cuff("Pommel ferrule",x,698,35,30)
    w.crystal("Set pommel diamond",x,782,80,135,"drop")
    outer=[(1470,738),(1485,763),(1496,766),(1523,736)]
    inner=[(1485,724),(1494,735),(1496,738),(1523,705)]
    w.spindle("Pommel seat",x,[(738,35),(722,32),(709,24),(699,21)],"violet",8)
    for face in (-1,1):
        pair_strips(w,"Gold pommel chevron",outer,inner,10,"gold",face*30)
    w.crystal("Suspended rose diamond",x,222,135,135,"rose",spin=True)
    equatorial_ring(w)


def export_staff(w,directory):
    scene=bpy.context.scene
    bpy.ops.object.select_all(action="DESELECT")
    for obj in w.collection.objects:
        obj.select_set(True)
    pos=w.root.location.copy()
    w.root.location=(0,0,0)
    scene.frame_end=FRAMES+1
    try:
        bpy.ops.export_scene.gltf(filepath=str(directory/f"Staff-{w.tier:02d}.glb"), use_selection=True,
                                  export_format="GLB", export_animation_mode="SCENE",
                                  export_anim_scene_split_object=False, export_force_sampling=True,
                                  export_frame_range=True, export_anim_slide_to_zero=True,
                                  export_cameras=False, export_lights=False)
    finally:
        w.root.location=pos
        scene.frame_end=FRAMES


def build_staffs(here, render=True):
    here=Path(here)
    directory=here/"staffs"/"build"
    directory.mkdir(exist_ok=True,parents=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.name="Spellsmith • Wizard staffs"
    scene.render.fps=24
    scene.frame_end=FRAMES
    finishes=staff_materials(directory)
    for number,(title,x,model) in enumerate([
            ("Walnut Crook",172,crook),("Silver Horns",458,twin_horns),("Sunwheel",774,sunwheel),
            ("Jeweled Crescent",1113,lunar),("Astral Compass",1523,astral)],1):
        w=Staff(number,title,x,finishes)
        model(w)
        export_staff(w,directory)
    scene.frame_set(1)
    bpy.ops.object.select_all(action="DESELECT")
    showcase(scene)
    (here/"previews").mkdir(exist_ok=True)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(here/"spellsmith_staffs.blend"),compress=True)
    if render:
        bpy.ops.render.render(write_still=True)
