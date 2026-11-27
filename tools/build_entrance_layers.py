"""Deterministic, offline extraction of the user-authorized 66.jpg (not generated art).

Requires the already-installed Pillow, numpy and OpenCV. Original pixels remain
unchanged; explicit object outlines are fitted into safe circular annuli, never
split between rings. Source ellipses are measured independently of old DSH data.
"""
from pathlib import Path
import hashlib
import json
import math
import cv2
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "assets/ui/entrance_v2"
QA = ROOT / "build/entrance-v2"
SOURCE = ROOT / "assets/ui/brand/world-entrance-66.jpg"
C = np.array([832.5, 474.5])
N = 1024
BANDS = {"outer": (320, 451), "middle": (184, 291), "inner": (84, 158)}
RADII = {"outer": 464, "middle": 305, "inner": 172}

# These contours were traced against the actual 1672 x 941 source, not old atlases.
# A rectangular entry is permitted only where the full object is well isolated.
OBJECTS = [
 ("whale", "outer", [(565,111),(590,74),(635,69),(650,48),(686,54),(701,30),(758,28),(768,57),(845,51),(892,51),(904,81),(851,145),(805,180),(708,204),(615,192),(566,154)], "blue"),
 ("satellite", "outer", [372,88,550,208], "blue"),
 ("moon", "outer", [912,39,1003,151], ""),
 ("saturn", "outer", [(1017,78),(1087,88),(1128,118),(1137,145),(1107,178),(1040,205),(986,191),(983,144)], ""),
 ("small_planet", "outer", [1170,110,1218,158], ""),
 ("pomegranate", "outer", [(467,213),(501,206),(536,223),(560,245),(578,269),(568,307),(526,313),(498,294),(462,280),(442,251)], ""),
 ("sprig", "outer", [546,185,600,244], ""),
 ("temple", "outer", [(416,311),(489,306),(526,335),(533,392),(388,392),(389,348)], ""),
 ("mountains", "outer", [(386,383),(435,404),(465,388),(496,413),(535,454),(531,473),(364,476),(366,430)], ""),
 ("snowflake", "outer", [388,484,440,531], ""),
 ("microscope", "outer", [(460,492),(491,499),(483,526),(505,550),(512,592),(491,614),(415,613),(410,590),(439,565),(436,544)], ""),
 ("computer", "outer", [(421,615),(493,603),(541,628),(560,677),(590,688),(586,706),(504,719),(455,680)], ""),
 ("controller", "outer", [529,694,620,753], ""),
 ("train", "outer", [(501,765),(541,754),(634,769),(699,804),(711,824),(674,833),(605,821),(543,800)], ""),
 ("phone", "outer", [(722,776),(771,786),(741,879),(695,861)], ""),
 ("polyhedron", "outer", [790,811,848,876], ""),
 ("dna", "outer", [848,779,922,893], ""),
 ("telescope", "outer", [(919,773),(977,750),(1009,769),(977,796),(994,862),(960,866),(953,814),(928,866),(912,860),(940,794)], ""),
 ("globe", "outer", [1018,696,1145,823], ""),
 ("windmills", "outer", [1105,625,1232,753], ""),
 ("distant_mountains", "outer", [(1117,592),(1156,589),(1227,631),(1220,655),(1104,646)], ""),
 ("yurt", "outer", [(1156,548),(1212,541),(1261,565),(1271,610),(1131,613),(1134,567)], ""),
 ("flower_branch", "outer", [(1139,473),(1169,459),(1206,477),(1228,484),(1250,504),(1284,512),(1295,542),(1269,535),(1225,520),(1182,514),(1153,501)], ""),
 ("lantern", "outer", [1210,378,1276,466], ""),
 ("headphones", "outer", [(1160,292),(1201,290),(1234,310),(1255,345),(1242,373),(1206,374),(1173,345),(1135,343),(1138,315)], ""),
 ("city", "outer", [(1090,214),(1121,216),(1138,182),(1156,207),(1174,193),(1190,212),(1204,228),(1233,289),(1087,292)], ""),
 ("woman_left", "middle", [(648,245),(697,241),(731,260),(751,292),(722,315),(709,351),(706,393),(656,401),(603,383),(605,342),(617,292)], "purple"),
 ("bird", "middle", [(741,213),(769,226),(795,243),(811,229),(831,238),(809,262),(799,275),(768,280),(752,259),(736,230)], ""),
 ("plant", "middle", [828,220,883,285], ""),
 ("man", "middle", [(902,229),(943,220),(976,233),(998,267),(986,295),(1009,323),(1009,383),(924,373),(911,322),(895,278)], ""),
 ("ginkgo", "middle", [(1011,284),(1032,277),(1058,290),(1078,321),(1067,339),(1032,336),(1000,313)], "gold"),
 ("herb", "middle", [1008,366,1093,430], ""),
 ("woman_right", "middle", [(1008,429),(1042,423),(1082,431),(1102,462),(1101,503),(1124,541),(1131,632),(1097,643),(1041,612),(1006,584),(985,544),(988,490)], ""),
 ("traveller", "middle", [(561,427),(593,422),(621,441),(653,463),(647,506),(668,545),(677,640),(634,644),(586,614),(559,574),(542,547),(526,516),(529,481)], ""),
 ("chip", "middle", [554,386,607,432], ""),
 ("fox", "middle", [(687,580),(705,587),(729,609),(716,640),(715,682),(739,704),(731,731),(689,743),(650,722),(635,701),(644,655),(658,612)], ""),
 ("cat", "middle", [724,649,835,709], ""),
 ("camera", "middle", [808,702,898,764], ""),
 ("iris", "middle", [(943,619),(978,615),(1008,632),(1029,659),(1004,696),(997,733),(957,746),(925,725),(918,686),(926,644)], "purple"),
 ("mushrooms", "middle", [1016,608,1098,690], ""),
 ("book", "inner", [(742,333),(780,334),(814,347),(833,377),(829,395),(785,412),(750,395),(732,357)], ""),
 ("cup", "inner", [(852,354),(899,350),(916,360),(934,358),(935,377),(918,394),(897,411),(859,403),(852,384)], ""),
 ("feather", "inner", [(714,377),(739,372),(732,404),(704,440),(685,445),(687,424)], ""),
 ("key", "inner", [(701,441),(724,445),(726,463),(712,476),(706,506),(690,523),(678,515),(688,493),(693,469),(685,460)], ""),
 ("butterfly", "inner", [(713,525),(735,529),(750,542),(779,535),(790,548),(779,566),(755,581),(728,576),(715,553)], "blue"),
 ("bottle", "inner", [778,557,830,627], ""),
 ("crane", "inner", [(856,568),(884,581),(890,545),(902,541),(906,579),(934,573),(927,591),(888,610),(862,593)], ""),
 ("shell", "inner", [922,474,988,546], ""),
 ("crystal", "inner", [(930,419),(950,408),(962,430),(978,435),(975,462),(940,465),(927,450)], ""),
]


# Refined after source-grid inspection: complete appendages own their pixels.
REFINED = {
 'satellite': [(379,122),(423,129),(436,116),(451,99),(470,96),(491,101),(506,113),(500,126),(483,131),(475,151),(542,175),(531,197),(462,174),(447,180),(428,173),(422,158),(424,149),(375,142)],
 'whale': [(564,109),(582,80),(629,75),(659,38),(695,36),(712,26),(779,28),(809,43),(861,42),(907,49),(921,71),(917,104),(901,124),(910,152),(873,180),(807,209),(727,219),(650,205),(601,187),(564,151)],
 'pomegranate': [(447,224),(466,213),(490,219),(510,207),(537,203),(558,190),(581,183),(608,198),(604,214),(586,220),(575,248),(566,263),(569,285),(559,306),(543,314),(520,312),(502,292),(478,283),(453,274),(443,255)],
 'temple': [393,298,542,398],
 'woman_left': [(648,241),(696,235),(735,255),(756,287),(735,311),(722,328),(712,368),(709,413),(661,416),(609,405),(584,390),(595,359),(611,318),(616,277)],
 'headphones': [(1154,293),(1190,287),(1227,298),(1255,325),(1256,360),(1231,393),(1208,391),(1199,374),(1175,359),(1154,374),(1134,364),(1132,341),(1144,318)],
 'key': [(718,442),(737,441),(751,453),(753,469),(735,483),(723,503),(715,513),(721,520),(713,529),(702,523),(697,529),(687,522),(706,491),(716,478),(710,461)],
 'feather': [(719,383),(735,377),(740,392),(728,421),(712,448),(701,470),(686,478),(692,454),(699,425),(705,401)],
 'crystal': [(938,389),(952,383),(964,402),(978,406),(987,431),(967,440),(936,436),(924,417)],
 'crane': [(850,559),(883,575),(887,542),(902,530),(908,572),(944,565),(947,579),(918,597),(884,612),(855,591)],
 'fox': [(688,583),(706,589),(733,610),(719,632),(714,660),(719,686),(739,700),(769,721),(785,731),(771,741),(744,741),(703,732),(665,711),(648,691),(645,674),(653,645),(668,618)],
 'mushrooms': [1014,601,1109,693],
 'iris': [(943,619),(978,615),(999,635),(1017,659),(1004,696),(997,733),(957,746),(925,725),(918,686),(926,644)],
 'globe': [1018,716,1146,825],
 'distant_mountains': [(1055,690),(1091,681),(1125,669),(1157,681),(1180,695),(1177,710),(1093,711),(1050,703)],
 'windmills': [(1131,649),(1155,654),(1171,632),(1215,619),(1224,624),(1207,643),(1206,671),(1212,711),(1220,720),(1201,728),(1158,732),(1135,720),(1137,684),(1118,667),(1117,660)],
 'flower_branch': [1146,449,1301,556],
 'lantern': [1226,378,1280,468],
 'telescope': [913,748,1018,869],
 'mountains': [362,374,537,469],
 'woman_right': [(1008,429),(1042,423),(1082,431),(1113,450),(1138,472),(1141,499),(1123,528),(1129,563),(1131,632),(1097,643),(1041,612),(1006,584),(985,544),(988,490)],
}
OBJECTS=[(name,ring,REFINED.get(name,outline),colour) for name,ring,outline,colour in OBJECTS if name!='sprig']
OBJECTS.sort(key=lambda item: ({'inner':0,'middle':1,'outer':2}[item[1]],0 if item[0]=='headphones' else (1 if item[0]=='lantern' else 2)))
POLAR = {
 'satellite':(-133,393),'pomegranate':(-151,392),'temple':(-164,393),'mountains':(-177,386),
 'snowflake':(175,435),'microscope':(160,398),'computer':(142,411),'controller':(128,359),
 'train':(113,418),'phone':(103,373),'polyhedron':(93,379),'dna':(82,389),'telescope':(65,404),
 'globe':(47,404),'windmills':(30,420),'distant_mountains':(30,337),'yurt':(15,409),
 'flower_branch':(1,420),'lantern':(-10,424),'headphones':(-23,402),'city':(-40,399),
 'small_planet':(-48,431),'saturn':(-63,393),'moon':(-80,394),'whale':(-108,389),
 'woman_left':(-130,236),'man':(-60,238),'ginkgo':(-38,255),'herb':(-16,243),
 'woman_right':(14,238),'iris':(57,240),'mushrooms':(39,267),'camera':(88,252),
 'cat':(110,238),'fox':(130,236),'traveller':(165,238),'chip':(-162,248),
 'bird':(-105,231),'plant':(-85,230),
}

STARS = [(180,165,22),(1481,157,23),(218,474,30),(1454,474,29),(451,808,23),(1235,800,26),(834,18,18),(834,916,20)]
MOONS = [(327,373,17),(318,413,18),(309,453,18),(307,495,18),(313,536,17),(327,578,14),
         (1340,371,15),(1352,412,18),(1358,454,20),(1358,496,19),(1349,536,17),(1339,577,14)]
DOTS = [(244,81),(219,127),(283,96),(325,74),(1337,80),(1365,91),(1429,71),
        (198,743),(220,767),(216,794),(195,807),(258,841),(1394,822),(1427,800),(1457,751),(1428,848)]

def region_mask(shape, spec):
    mask = np.zeros(shape[:2], np.uint8)
    if len(spec)==4 and isinstance(spec[0],int):
        x0,y0,x1,y1=spec; mask[y0:y1,x0:x1]=255
    else:
        cv2.fillPoly(mask,[np.array(spec,np.int32)],255)
    return mask.astype(np.float32)/255

def save_rgba(path, rgb, alpha):
    Image.fromarray(np.uint8(np.clip(np.dstack([rgb,alpha[...,None]]),0,1)*255+.5)).save(path)

def fit_source_ellipses(gray):
    measured=[]
    for a,b in [(472,455),(310,302),(170,166),(72,71)]:
        pts=[]
        for angle in np.linspace(0,math.tau,1800,endpoint=False):
            rr=np.arange(-6,6.1,.5)
            xx=np.rint(835+(a+rr)*np.cos(angle)).astype(int)
            yy=np.rint(474+(b+rr)*np.sin(angle)).astype(int)
            ok=(xx>=0)&(xx<gray.shape[1])&(yy>=0)&(yy<gray.shape[0]);xx=xx[ok];yy=yy[ok]
            if len(xx) and gray[yy,xx].min()<120:
                k=np.argmin(gray[yy,xx]);pts.append((xx[k],yy[k]))
        ellipse=cv2.fitEllipse(np.array(pts,np.float32))
        measured.append({"center":list(ellipse[0]),"diameters":list(ellipse[1]),"angle":ellipse[2],"samples":len(pts)})
    return measured

def main():
    DEST.mkdir(parents=True,exist_ok=True);QA.mkdir(parents=True,exist_ok=True)
    src=np.array(Image.open(SOURCE).convert('RGB')).astype(np.float32)/255
    h,w=src.shape[:2]
    if (w,h)!=(1672,941): raise ValueError("Re-trace contours for a different source size")
    gray=cv2.cvtColor(np.uint8(src*255),cv2.COLOR_RGB2GRAY)
    measured=fit_source_ellipses(gray)
    # Close fine ink/colour, then smooth: removes every illustrated contour from paper.
    clean=cv2.morphologyEx(cv2.medianBlur(np.uint8(src*255),9),cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(61,61))).astype(np.float32)/255
    paper_est=cv2.GaussianBlur(clean,(0,0),4)
    patch=src[220:348,15:143]
    grain=patch-cv2.GaussianBlur(patch,(0,0),2)
    grain=np.tile(grain,(math.ceil(h/128),math.ceil(w/128),1))[:h,:w]
    paper=np.array([241,230,206])/255+(paper_est-paper_est.mean((0,1)))*.35+grain*.32
    # Feather the outer border into exactly the app's paper colour.
    yy,xx=np.mgrid[:h,:w];edge=np.minimum.reduce([xx/70,yy/55,(w-1-xx)/70,(h-1-yy)/55]).clip(0,1)[...,None]
    paper=paper*edge+(np.array([241,230,206])/255)*(1-edge)
    Image.fromarray(np.uint8(paper.clip(0,1)*255+.5)).save(DEST/'paper.png')
    # Unblend against the measured paper. Ink opacity is stored in PNG, no runtime shader.
    deficit=np.maximum(paper_est-src,0)
    alpha=(np.max(deficit/np.maximum(paper_est,.01),axis=2)).clip(0,1)
    alpha*=np.clip((alpha-.035)/.045,0,1)
    fg=(src-paper_est*(1-alpha[...,None]))/np.maximum(alpha[...,None],.001)
    fg=fg.clip(0,1)
    mono=np.repeat(np.mean(fg,axis=2)[...,None],3,axis=2)
    # Erase only the old elliptical boundary strokes; replace with true circles.
    boundaries=np.zeros((h,w),np.uint8)
    for e in measured:
        cv2.ellipse(boundaries,((e['center'][0],e['center'][1]),(e['diameters'][0],e['diameters'][1]),e['angle']),255,12,cv2.LINE_AA)
    alpha_no_rings=alpha*(1-boundaries/255)
    claimed=np.zeros((h,w),np.float32)
    decor_claimed=np.zeros((h,w),np.float32)
    placements=[]
    canvases={key:Image.new('RGBA',(N,N)) for key in BANDS}
    colors={key:Image.new('RGBA',(N,N)) for key in BANDS}
    annotation=Image.open(SOURCE).convert('RGB');annotate=ImageDraw.Draw(annotation)
    locals_data=[]
    extracted=[]
    for index,(name,ring,outline,color) in enumerate(OBJECTS):
        mask=region_mask(src.shape,outline)
        mask=cv2.dilate(mask,np.ones((5,5),np.uint8))
        # Explicit ownership takes precedence over neighbouring masks.
        mask*=1-claimed
        claimed=np.maximum(claimed,mask)
        a=alpha_no_rings*mask
        support=cv2.dilate((a>.17).astype(np.uint8),np.ones((7,7),np.uint8))
        a*=support
        ys,xs=np.nonzero(a>.08)
        if not len(xs): raise ValueError('Empty '+name)
        x0,x1=xs.min(),xs.max()+1;y0,y1=ys.min(),ys.max()+1
        decor_claimed[max(0,y0-6):y1+6,max(0,x0-6):x1+6]=1
        # Repair only 1-2px gaps where old ellipse strokes intersected the object.
        repaired=cv2.morphologyEx(a,cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(3,3)))
        a=np.where((boundaries>0)&(mask>0),np.maximum(a,repaired*.85),a)
        offset=np.array([(x0+x1)/2,(y0+y1)/2])-C
        theta=math.atan2(offset[1],offset[0])
        lo,hi=BANDS[ring]
        # Keep polar ordering and natural object aspect ratio; minimize movement.
        r=float(np.clip(np.linalg.norm(offset),(lo+hi)/2-10,(lo+hi)/2+10))
        if name in POLAR:
            angle,r=POLAR[name];theta=math.radians(angle)
        target=np.array([math.cos(theta),math.sin(theta)])*r
        points=np.stack([xs-(x0+x1)/2,ys-(y0+y1)/2],axis=1)
        scale=1.0
        sample=points[::max(1,len(points)//700)]
        candidates=np.linspace(lo+15,hi-15,32)
        direction=np.array([math.cos(theta),math.sin(theta)])
        while scale>.18:
            distances=np.linalg.norm(sample[None,:,:]*scale+candidates[:,None,None]*direction,axis=2)
            viable=(distances.min(1)>=lo+4)&(distances.max(1)<=hi-4)
            if viable.any():
                options=candidates[viable];r=options[np.argmin(abs(options-r))];target=direction*r
                break
            scale*=.985
        # Exact final audit against every nontransparent original pixel.
        while np.linalg.norm(points*scale+target,axis=1).min()<lo+3 or np.linalg.norm(points*scale+target,axis=1).max()>hi-3:
            scale*=.995
        crop=np.uint8(np.dstack([mono[y0:y1,x0:x1],a[y0:y1,x0:x1,None]])*255+.5)
        im=Image.fromarray(crop)
        size=(max(1,round(im.width*scale)),max(1,round(im.height*scale)))
        im=im.resize(size,Image.Resampling.LANCZOS)
        pos=tuple(np.rint(target+N/2-np.array(size)/2).astype(int))
        # Only six selected objects carry subdued, original-hue colour washes.
        colour_image=Image.new('RGBA',size)
        if color:
            hue={'blue':np.array([126,151,166])/255,'purple':np.array([155,139,166])/255,'gold':np.array([193,161,107])/255}[color]
            normalized=src[y0:y1,x0:x1]/np.maximum(paper_est[y0:y1,x0:x1],.01)
            if color=='blue': chroma=np.clip((normalized[:,:,2]-normalized[:,:,0]-.015)*5,0,.32)
            elif color=='purple': chroma=np.clip((normalized[:,:,2]-normalized[:,:,1]-.012)*6,0,.32)
            else: chroma=np.clip((normalized[:,:,0]-normalized[:,:,2]-.02)*5,0,.32)
            # Restrict whale pigment to the tail, not all the surrounding water.
            if name=='whale': chroma*=np.clip((710-np.arange(x0,x1))[None,:]/45,0,1)
            ca=chroma*mask[y0:y1,x0:x1]
            col=np.uint8(np.dstack([np.broadcast_to(hue,(*ca.shape,3)),ca[...,None]])*255+.5)
            colour_image=Image.fromarray(col).resize(size,Image.Resampling.LANCZOS)
        bounds=np.linalg.norm(points*scale+target,axis=1)
        item={'id':name,'ring':ring,'position':target.round(3).tolist(),'source_bounds':[int(x0),int(y0),int(x1),int(y1)],'scale':round(scale,5),'radial_min':round(float(bounds.min()),3),'radial_max':round(float(bounds.max()),3),'colour':color}
        placements.append(item)
        extracted.append({'item':item,'image':im,'pigment':colour_image,'target':target,'theta':theta,'points':points,'scale':scale})
        annotate.line(list(zip(xs[::max(1,len(xs)//60)],ys[::max(1,len(ys)//60)])),fill=(160,80,40),width=1)
        annotate.text((int((x0+x1)/2),int((y0+y1)/2)),str(index+1),fill=(200,20,30))
    # Pack complete silhouettes by their actual angular footprint, preserving
    # cyclic order. Empty gaps are redistributed rather than allowing overlap.
    for ring in BANDS:
        entries=sorted([e for e in extracted if e['item']['ring']==ring],key=lambda e:e['theta']%math.tau)
        spans=[]
        for e in entries:
            pts=e['points']*e['scale']+e['target']
            angles=np.angle((pts[:,0]+1j*pts[:,1])*np.exp(-1j*e['theta']))
            spans.append((float(angles.min()),float(angles.max())))
        widths=np.array([b-a for a,b in spans]);gap_min=.008
        while widths.sum()+len(entries)*gap_min>math.tau:
            spans=[]
            for e in entries:
                e['scale']*=.97
                size=(max(1,round(e['image'].width*.97)),max(1,round(e['image'].height*.97)))
                e['image']=e['image'].resize(size,Image.Resampling.LANCZOS);e['pigment']=e['pigment'].resize(size,Image.Resampling.LANCZOS)
                pts=e['points']*e['scale']+e['target']
                angles=np.angle((pts[:,0]+1j*pts[:,1])*np.exp(-1j*e['theta']))
                spans.append((float(angles.min()),float(angles.max())))
            widths=np.array([b-a for a,b in spans])
        remaining=math.tau-widths.sum()
        desired=np.array([e['theta']%math.tau for e in entries])
        raw_gaps=[]
        for i in range(len(entries)):
            j=(i+1)%len(entries)
            delta=(desired[j]-desired[i])%math.tau
            raw_gaps.append(max(gap_min,delta+spans[j][0]-spans[i][1]))
        free=remaining-gap_min*len(entries)
        gaps=np.array(raw_gaps);gaps=gap_min+free*gaps/gaps.sum()
        centres=[];cursor=0.
        for i,(left,right) in enumerate(spans):
            centres.append(cursor-left);cursor+=widths[i]+gaps[i]
        phase=np.mean(np.unwrap(desired)-np.array(centres))
        for e,new_theta in zip(entries,np.array(centres)+phase):
            r=np.linalg.norm(e['target']);e['target']=np.array([math.cos(new_theta),math.sin(new_theta)])*r
            # A modest angular shift must still pass the radial constraint.
            lo,hi=BANDS[ring];scale=e['scale'];pts=e['points'];old_scale=scale
            while np.linalg.norm(pts*scale+e['target'],axis=1).min()<lo+3 or np.linalg.norm(pts*scale+e['target'],axis=1).max()>hi-3:
                scale*=.99
            if scale<old_scale:
                ratio=scale/old_scale;size=(max(1,round(e['image'].width*ratio)),max(1,round(e['image'].height*ratio)))
                e['image']=e['image'].resize(size,Image.Resampling.LANCZOS);e['pigment']=e['pigment'].resize(size,Image.Resampling.LANCZOS)
            item=e['item'];item['position']=e['target'].round(3).tolist();item['scale']=round(scale,5)
            radial=np.linalg.norm(pts*scale+e['target'],axis=1);item['radial_min']=round(float(radial.min()),3);item['radial_max']=round(float(radial.max()),3)
            item['angle_shift_degrees']=round(math.degrees(new_theta-e['theta'])%360,3)
            name=item['id'];pos=tuple(np.rint(e['target']+N/2-np.array(e['image'].size)/2).astype(int))
            # Individual originals are retained for per-object visual audit.
            e['image'].save(DEST/(name+'-object.png'))
            if item['colour']: e['pigment'].save(DEST/(name+'-colour.png'))
            if name in ['butterfly','iris','feather']:
                e['image'].save(DEST/(name+'-local.png'));e['pigment'].save(DEST/(name+'-colour.png'));locals_data.append(item)
            else:
                canvases[ring].alpha_composite(e['image'],pos)
            colors[ring].alpha_composite(e['pigment'],pos)
    # Small remaining motifs stay with their annulus, but never bridge a safe gap.
    radius=np.hypot(xx-C[0],yy-C[1])
    for ring,(lo,hi) in BANDS.items():
        residual=np.zeros_like(alpha_no_rings)
        residual_rgba=np.uint8(np.dstack([mono,residual[...,None]])*255+.5)
        residual_image=Image.fromarray(residual_rgba).crop((int(C[0]-N/2),int(C[1]-N/2),int(C[0]+N/2),int(C[1]+N/2)))
        # Objects take ownership; residual line fragments are excluded near objects.
        canvases[ring].alpha_composite(residual_image)
        colors[ring].save(DEST/(ring+'-colour.png'))
        # Underlay pigment first, stable ink second.
        canvases[ring].save(DEST/(ring+'-objects.png'))
        # Fine true-circle boundaries independent of old source distortion.
        edges=Image.new('RGBA',(N*3,N*3));pen=ImageDraw.Draw(edges)
        for r in [RADII[ring]-1.6,RADII[ring]+1.1]:
            box=tuple((np.array([N/2-r,N/2-r,N/2+r,N/2+r])*3).tolist())
            pen.ellipse(box,outline=(100,83,63,155),width=2)
        edges=edges.resize((N,N),Image.Resampling.LANCZOS)
        canvases[ring].alpha_composite(edges)
        canvases[ring].save(DEST/(ring+'-line.png'))
    # Decorations own only the source outside the measured outer ellipse.
    e=measured[0];phi=math.radians(e['angle']);dx=xx-e['center'][0];dy=yy-e['center'][1]
    ex=dx*math.cos(phi)+dy*math.sin(phi);ey=-dx*math.sin(phi)+dy*math.cos(phi)
    elliptical=np.sqrt((ex/(e['diameters'][0]/2))**2+(ey/(e['diameters'][1]/2))**2)
    decor_alpha=alpha*np.clip((alpha-.08)/.06,0,1)*(1-decor_claimed)*(elliptical>1.025)
    ambient=[]
    for kind,objects in [('star',STARS),('moon',MOONS),('dot',[(x,y,3) for x,y in DOTS])]:
        for i,(x,y,r) in enumerate(objects):
            mask=np.zeros((h,w),np.uint8);cv2.circle(mask,(x,y),r,255,-1)
            ma=mask/255
            crop_alpha=decor_alpha*ma
            if kind=='star': crop_alpha=alpha*ma*(1-decor_claimed)
            crop=(max(0,x-r-1),max(0,y-r-1),min(w,x+r+2),min(h,y+r+2))
            x0,y0,x1,y1=crop
            filename=f'{kind}-{i:02}.png'
            save_rgba(DEST/filename,mono[y0:y1,x0:x1],crop_alpha[y0:y1,x0:x1])
            ambient.append({'id':filename,'kind':kind,'position':[(x0+x1)/2,(y0+y1)/2],'phase':round(i*1.713,4)})
            decor_alpha*=1-ma
    save_rgba(DEST/'decorations.png',mono,decor_alpha)
    config={'source':'assets/ui/brand/world-entrance-66.jpg','source_sha256':hashlib.sha256(SOURCE.read_bytes()).hexdigest(),'source_size':[w,h],'center':C.tolist(),'measured_ellipses':measured,'canvas_size':N,'radii':RADII,'safe_bands':BANDS,'objects':placements,'local_objects':locals_data,'ambient':ambient,'periods':[150,110,80],'opacity':'Offline PNG unblending; stable ink separate from colour washes; no Canvas shader','dependencies':'Existing Pillow, numpy, OpenCV; no new packages'}
    (DEST/'layout.json').write_bytes(json.dumps(config,ensure_ascii=False,indent=2).encode('utf-8'))
    annotation.save(QA/'source-contours.jpg')
    preview=Image.open(DEST/'paper.png').convert('RGBA')
    preview.alpha_composite(Image.open(DEST/'decorations.png'))
    for item in ambient:
        im=Image.open(DEST/item['id']);pos=tuple(np.rint(np.array(item['position'])-np.array(im.size)/2).astype(int));preview.alpha_composite(im,pos)
    for ring in BANDS:
        pos=tuple(np.rint(C-N/2).astype(int));preview.alpha_composite(colors[ring],pos);preview.alpha_composite(canvases[ring],pos)
    for item in locals_data:
        for suffix in ['-colour.png','-local.png']:
            im=Image.open(DEST/(item['id']+suffix));pos=tuple(np.rint(C+np.array(item['position'])-np.array(im.size)/2).astype(int));preview.alpha_composite(im,pos)
    preview.save(QA/'reassembled.png')
    print(f'Extracted {len(placements)} complete object outlines, {len(ambient)} ambient sprites; measured {len(measured)} ellipses.')
    print(json.dumps([{'id':p['id'],'scale':p['scale']} for p in placements if p['scale']<.6]))

if __name__=='__main__': main()
