import math
from pathlib import Path
from animation import SWEEP_INTERVALS, SWEEP_END, FALL_ANGLES, CONTACT
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

LANCZOS = Image.Resampling.LANCZOS
FONT_DIR = Path('/System/Library/Fonts/Supplemental')


def lettering(text, size, spacing, font):
    face = ImageFont.truetype(str(FONT_DIR/font), size*3)
    advances = [round(face.getlength(c))+spacing*3 for c in text]
    mask = Image.new('L',(sum(advances)+30, size*6))
    draw = ImageDraw.Draw(mask)
    x = 10
    for char, width in zip(text, advances):
        draw.text((x,0),char,font=face,fill=255)
        x += width
    return mask.crop(mask.getbbox())


def result(winner):
    overlay = Image.new('RGBA',(1398,1398))
    ink = ImageDraw.Draw(overlay)
    gold = '#efbd67'
    def title(text, y, size, spacing, font='Georgia.ttf', bottom=(216,145,54)):
        mask = lettering(text,size,spacing,font)
        glyphs = Image.new('RGBA',mask.size)
        fill = ImageDraw.Draw(glyphs)
        for row in range(mask.height):
            amount = row/mask.height
            color = tuple(round(a*(1-amount)+b*amount) for a,b in zip((255,247,209),bottom))
            fill.line((0,row,mask.width,row),color)
        glyphs.putalpha(mask)
        overlay.alpha_composite(glyphs,(699-mask.width//2,y*3-mask.height//2))
    ink.polygon([(603,153),(649,182),(699,123),(749,182),(795,153),(775,220),(623,220)],gold)
    ink.line((625,233,773,233),gold,7)
    for x,y in [(603,153),(699,123),(795,153)]:
        ink.ellipse((x-8,y-8,x+8,y+8),'#ffedb6')
    title('CHECKMATE',113,42,1)
    title(winner+' WINS',159,17,4,'Arial Bold.ttf',(255,241,205))
    for x in [306,1000]:
        ink.line((x,477,x+92,477),gold,3)
    ink.rounded_rectangle((441,1146,957,1281),radius=68,fill='#0a1b20',outline=gold,width=4)
    title('New game',403,22,0,'Arial Bold.ttf',(255,232,177))
    image=overlay.resize((466,466),LANCZOS)
    return image.crop((89,32,377,176)), image.crop((137,376,329,432))


def sweep(direction):
    rows=SWEEP_INTERVALS+1
    atlas=Image.new('RGBA',(12*32,rows*48))
    for j in range(rows):
        row=Image.open('out/sweep%d.png'%(j*direction)).convert('RGBA')
        progress=j/SWEEP_INTERVALS
        angle=math.radians(55.5-22.5*progress)
        for i in range(12):
            tile=Image.new('RGBA',(72,112))
            draw=ImageDraw.Draw(tile)
            ry=round(22*math.sin(angle))
            draw.ellipse((11,84-ry,65,85+ry),(3,8,10,210))
            tile=tile.filter(ImageFilter.GaussianBlur(2))
            piece=row.crop((180*i,0,180*i+180,240)).resize((90,120),LANCZOS)
            tile.alpha_composite(lit_piece(piece,i//6),(-9,84-round(60+.45*60*math.cos(angle))))
            if j and i%6!=5:
                tile=tile.filter(ImageFilter.GaussianBlur(progress**2*1.53))
            atlas.paste(tile.crop((0,3,72,111)).resize((32,48),LANCZOS),(i*32,j*48))
    return atlas


def lit_piece(frame, side):
    if side==0:
        return frame
    r,g,b,a=frame.split()
    return Image.merge('RGBA',(r.point(lambda v: 6+.976*v),g.point(lambda v: 8+.968*v),
                               b.point(lambda v: 13+.949*v),a))


def portrait(side):
    atlas=Image.new('RGBA',(72*5,112*math.ceil((SWEEP_INTERVALS+1)/5)))
    for j in range(SWEEP_INTERVALS+1):
        frame=Image.open('out/king%d_%d.png'%(side,j)).convert('RGBA')
        tile=Image.new('RGBA',frame.size)
        pitch=math.radians(55.5-22.5*j/SWEEP_INTERVALS)
        ry=round(44*math.sin(pitch))
        ImageDraw.Draw(tile).ellipse((22,168-ry,122,168+ry),(3,8,10,210))
        tile=tile.filter(ImageFilter.GaussianBlur(4))
        tile.alpha_composite(lit_piece(frame,side))
        atlas.paste(tile.resize((72,112),LANCZOS),(j%5*72,j//5*112))
    return atlas


def topple(side):
    frames=[]
    for j in range(len(FALL_ANGLES)):
        frame=Image.open('out/fall%d_%d.png'%(side,j)).convert('RGBA')
        tile=Image.new('RGBA',frame.size)
        reach=max(0,min(1,(j/CONTACT-.4)/.6))
        ImageDraw.Draw(tile).ellipse((56+reach*100,284,244+reach*322,390),fill=(5,5,10,190))
        tile=tile.filter(ImageFilter.GaussianBlur(13))
        tile.alpha_composite(lit_piece(frame,side))
        frames.append(tile.resize((171,122),LANCZOS))
    return frames


def pack_falls(assets):
    sides=[topple(0),topple(1)]
    boxes=[]
    x=y=bottom=width=0
    for pair in zip(*sides):
        alpha=ImageChops.lighter(*(im.getchannel('A') for im in pair))
        left,top,right,base=alpha.getbbox()
        w,h=right-left,base-top
        if x+w>868:
            x,y=0,bottom
        boxes.append([x,y,w,h,left,top])
        bottom=max(bottom,y+h)
        x+=w
        width=max(width,x)
    for side,frames in enumerate(sides):
        atlas=Image.new('RGBA',(width,bottom))
        for im,(x,y,w,h,left,top) in zip(frames,boxes):
            atlas.paste(im.crop((left,top,left+w,top+h)),(x,y))
        assets['Fall'+str(side)]=atlas
    return boxes


def light():
    im=Image.new('RGBA',(466,466))
    for y in range(466):
        for x in range(466):
            r=math.hypot(x-233,y-233)
            edge=min(1,r/232)
            band=min(1,abs(y-241)/135)
            im.putpixel((x,y),(3,12,18,round(80+85*edge**2+84*band**2)))
    tile=im.resize((48,48),LANCZOS)
    atlas=Image.new('RGBA',(48,8*48))
    alpha=tile.getchannel('A')
    for j in range(8):
        tile.putalpha(alpha.point(lambda a: a*(j+1)/8))
        atlas.paste(tile,(0,j*48))
    return atlas


def flare():
    im=Image.new('RGBA',(160,160))
    for y in range(160):
        for x in range(160):
            dx,dy=abs(x-80),abs(y-80)
            r=math.hypot(dx,dy)
            glow=math.exp(-r/21)*.95
            rays=math.exp(-dy/1.4-dx/35)+math.exp(-dx/1.2-dy/21)
            ring=.42*math.exp(-((r-57)/2)**2)
            alpha=min(1,glow+rays+ring)*min(1,max(0,(80-r)/12))
            im.putpixel((x,y),(255,round(156+95*glow),round(38+200*glow),round(255*alpha)))
    return im.resize((128,128),LANCZOS)


def pack(dst,xml):
    impact=SWEEP_END+CONTACT
    timeline={'SWEEP_END':SWEEP_END,'SWEEP_INTERVALS':SWEEP_INTERVALS,
              'IMPACT':impact,'LAST_FALL':len(FALL_ANGLES)-1,'CURTAIN':impact+24}
    marble=Image.open('out/marble.png').convert('RGBA').resize((432,432),LANCZOS)
    assets={'Marble':marble,'Shade':light(),'Flare':flare()}
    for side,winner in enumerate(['BLACK','WHITE']):
        assets['Sweep'+str(side)]=sweep(1 if side==0 else -1)
        assets['King'+str(side)]=portrait(side)
        assets['Win'+str(side)],assets['Restart']=result(winner)
    boxes=pack_falls(assets)
    with open('source/FinaleFrames.mc','w') as f:
        for key,value in timeline.items():
            print(f'const {key} = {value};',file=f)
        print('const FALL_RECTS = [\n    '+',\n    '.join(map(str,boxes))+'\n];',file=f)
    for key,img in assets.items():
        img.save(dst/(key+'.png'))
        mode='automaticPalette="false"' if key=='Marble' else 'automaticPalette="false" packingFormat="png"'
        xml.append(f'    <bitmap id="{key}" filename="{key}.png" {mode}/>')
