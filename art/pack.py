import json, math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
dst=Path('resources/drawables')
poses=json.load(open('out/poses.json'))
xml=['<drawables>','    <bitmap id="LauncherIcon" filename="launcher_icon.png"/>']
data=[]
bg=Image.new('RGBA',(932,932),'#050909')
d=ImageDraw.Draw(bg)
for r in range(459,0,-1):
    f=1-r/460
    d.ellipse((466-r,466-r,466+r,466+r),(int(6+18*f),int(16+42*f),int(16+37*f)))
for i in range(120):
    a=i*math.pi/60
    def polar(r):return (466+r*math.cos(a),466+r*math.sin(a))
    d.line([polar(445 if i%5==0 else 452),polar(458)],'#bc9355' if i%5==0 else '#395048',3)
for j in range(17):
    points=poses[str(j)]
    rows=[(233-points[r*9][0],points[r*9][1]) for r in range(9)]
    data.append([v for pair in rows for v in pair])
    b=Image.open('out/board%d.png'%j).convert('RGBA')
    base=bg.copy()
    shadow=Image.new('RGBA',base.size)
    shadow.putalpha(b.getchannel('A').filter(ImageFilter.GaussianBlur(16)))
    base.alpha_composite(shadow,(0,18))
    base.alpha_composite(b)
    board=base.convert('RGB').resize((466,466),Image.Resampling.LANCZOS)
    if j%8: board=board.resize((280,280),Image.Resampling.LANCZOS)
    men=Image.open('out/men%d.png'%j).convert('RGBA')
    count=1 if j<=8 else 2
    atlas=Image.new('RGBA',(12*48,80*count))
    for r in range(count):
        rank=4*r+2 if count==2 else 0
        scale=rows[rank][0]/4
        for i in range(12):
            piece=men.crop((180*i,0,180*i+180,240))
            w,h=round(1.5*scale),round(2*scale)
            piece=piece.resize((w,h),Image.Resampling.LANCZOS)
            tile=Image.new('RGBA',(48,80))
            sh=ImageDraw.Draw(tile)
            rx=scale*(.33 if i%6==0 else .4)
            ry=rx*math.sin(math.radians(73-35*j/16))
            sh.ellipse((25-rx,61-ry,26+rx,62+ry),fill=(4,5,7,210))
            tile=tile.filter(ImageFilter.GaussianBlur(1.6))
            tile.alpha_composite(piece,(24-w//2,60-round(h/2+.45*scale*math.cos(math.radians(73-35*j/16)))))
            atlas.alpha_composite(tile,(48*i,80*r))
            if j==8 and i==1:
                icon=Image.new('RGBA',(64,64),'#103934')
                icon.alpha_composite(tile,(8,-6))
                icon.save(dst/'launcher_icon.png')
    for name,img in [('Board',board),('Men',atlas)]:
        key=name+str(j)
        img.save(dst/(key+'.png'))
        xml.append(f'    <bitmap id="{key}" filename="{key}.png" automaticPalette="true"/>')
(dst/'drawables.xml').write_text('\n'.join(xml+['</drawables>','']))
with open('source/Poses.mc','w') as f:
    for name in ['Board','Men']:
        refs=', '.join('Rez.Drawables.'+name+str(j) for j in range(17))
        print(f'const {name.upper()}_IDS = [{refs}];',file=f)
    print('const ROWS = [\n    '+',\n    '.join(map(str,data))+'\n];',file=f)
