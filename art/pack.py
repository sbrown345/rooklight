import json, math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
dst=Path('resources/drawables')
poses=json.load(open('out/poses.json'))
xml=['<drawables>','    <bitmap id="LauncherIcon" filename="launcher_icon.png"/>']
corners=[]
centers=[]
order=[]
bg=Image.new('RGBA',(932,932),'#050909')
d=ImageDraw.Draw(bg)
for r in range(459,0,-1):
    f=1-r/460
    d.ellipse((466-r,466-r,466+r,466+r),(int(6+18*f),int(16+42*f),int(16+37*f)))
for i in range(120):
    a=i*math.pi/60
    def polar(r):return (466+r*math.cos(a),466+r*math.sin(a))
    d.line([polar(445 if i%5==0 else 452),polar(458)],'#bc9355' if i%5==0 else '#395048',3)
backdrop=bg.convert('RGB').resize((466,466),Image.Resampling.LANCZOS)
backdrop.save(dst/'Dial.png')
xml.append('    <bitmap id="Dial" filename="Dial.png" automaticPalette="true"/>')
palette=Image.new('RGB',(466,932))
palette.paste(backdrop)
palette.paste(Image.open('out/board8.png').resize((466,466)),(0,466))
palette=palette.quantize(224)
for j in range(19):
    frame=poses[str(j)]
    points=frame['corners']
    corners.append([v for point in points for v in point])
    xs,ys=zip(*frame['centers'])
    centers.append(list(xs+ys))
    order.append(sorted(range(64),key=lambda i:ys[i]))
    b=Image.open('out/board%d.png'%j).convert('RGBA')
    base=bg.copy()
    shadow=Image.new('RGBA',base.size)
    shadow.putalpha(b.getchannel('A').filter(ImageFilter.GaussianBlur(16)))
    base.alpha_composite(shadow,(0,18))
    base.alpha_composite(b)
    board=base.convert('RGB').resize((466,466),Image.Resampling.LANCZOS)
    if j<=16:
        board=board.crop((33,61,433,405)).quantize(palette=palette,dither=Image.Dither.NONE).convert('RGB')
    men=Image.open('out/men%d.png'%j).convert('RGBA')
    count=2 if j==18 else 1
    atlas=Image.new('RGBA',(12*48,80*count))
    for r in range(count):
        rank=4*r+2 if count==2 else 0
        scale=(233-points[rank*9][0])/4 if count==2 else frame['scale']
        for i in range(12):
            piece=men.crop((180*i,0,180*i+180,240))
            w,h=round(1.5*scale),round(2*scale)
            piece=piece.resize((w,h),Image.Resampling.LANCZOS)
            tile=Image.new('RGBA',(48,80))
            tile.alpha_composite(piece,(24-w//2,60-round(h/2+.45*scale*math.cos(frame['elevation']))))
            atlas.alpha_composite(tile,(48*i,80*r))
            if j==8 and i==1:
                icon=Image.new('RGBA',(64,64),'#103934')
                icon.alpha_composite(tile,(8,-6))
                icon.save(dst/'launcher_icon.png')
    for name,img in [('Board',board),('Men',atlas)]:
        key=name+str(j)
        img.save(dst/(key+'.png'))
        xml.append(f'    <bitmap id="{key}" filename="{key}.png" automaticPalette="true"/>')


def projected_shadow(silhouette, blur, opacity):
    cast=Image.new('RGBA',(64,88),(5,9,15,0))
    mask=silhouette.transform((64,88),Image.Transform.AFFINE,
        (1,.65,-20.8,0,1.65,-1),Image.Resampling.BICUBIC)
    cast.putalpha(mask.filter(ImageFilter.GaussianBlur(blur)).point(lambda v:v*opacity))
    return cast


def floor_atlas():
    sheet=Image.new('RGBA',(12*64,4*88+3*64))
    silhouettes=Image.open('out/men18.png').convert('RGBA')
    for band,j in enumerate([0,8,16]):
        a=math.radians(73-35*j/16)
        mirror=Image.open('out/mirror%d.png'%j).convert('RGBA')
        for i in range(12):
            crop=(180*i,0,180*i+180,240)
            reflection=mirror.crop(crop).transpose(Image.Transpose.FLIP_TOP_BOTTOM)
            reflection=reflection.resize((60,80),Image.Resampling.LANCZOS)
            tile=Image.new('RGBA',(64,88))
            tile.alpha_composite(reflection,(0,32-40+round(18*math.cos(a))))
            tile=tile.filter(ImageFilter.GaussianBlur(.8))
            opacity=tile.getchannel('A')
            for y in range(88):
                fade=max(0,1-max(0,y-32)/55)
                strength=(.2+.27*math.cos(a))*fade
                opacity.paste(opacity.crop((0,y,64,y+1)).point(lambda v:v*strength),(0,y))
            tile.putalpha(opacity)
            silhouette=silhouettes.crop(crop).getchannel('A').resize((60,80),Image.Resampling.LANCZOS)
            if band==1:
                sheet.alpha_composite(projected_shadow(silhouette,3,.31),(64*i,3*88))
            glint=tile.crop((0,16,64,80)).filter(ImageFilter.GaussianBlur(1))
            glint.putalpha(glint.getchannel('A').point(lambda v:v*.78))
            sheet.alpha_composite(glint,(64*i,4*88+band*64))
            radius=13 if i%6==0 else 16
            depth=round(radius*math.sin(a))
            foot=Image.new('RGBA',(64,88))
            ImageDraw.Draw(foot).ellipse((30-radius,32-depth,31+radius,33+depth),(4,7,11,194))
            tile.alpha_composite(projected_shadow(silhouette,1.8,.46))
            tile.alpha_composite(foot.filter(ImageFilter.GaussianBlur(1.3)))
            sheet.alpha_composite(tile,(64*i,band*88))
    sheet.save(dst/'Floor.png')

floor_atlas()
xml.append('    <bitmap id="Floor" filename="Floor.png" automaticPalette="false" packingFormat="png"/>')
from lobby import pack_menu
pack_menu(dst,xml)
from finish import pack
pack(dst,xml)
(dst/'drawables.xml').write_text('\n'.join(xml+['</drawables>','']))
with open('source/Poses.mc','w') as f:
    for name in ['Board','Men']:
        refs=', '.join('Rez.Drawables.'+name+str(j) for j in range(19))
        print(f'const {name.upper()}_IDS = [{refs}];',file=f)
    for name,values in [('CORNERS',corners),('CENTERS',centers),('DRAW_ORDER',order)]:
        print('const '+name+' = [\n    '+',\n    '.join(map(str,values))+'\n];',file=f)
