import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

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
    return overlay.resize((466,466),LANCZOS).crop((56,32,410,430))


def sweep(direction):
    atlas=Image.new('RGBA',(12*72,4*112))
    for j in range(4):
        row=Image.open('out/sweep%d.png'%(j*direction)).convert('RGBA')
        angle=math.radians(55.5-7.5*j)
        for i in range(12):
            tile=Image.new('RGBA',(72,112))
            draw=ImageDraw.Draw(tile)
            ry=round(22*math.sin(angle))
            draw.ellipse((11,84-ry,65,85+ry),(3,8,10,210))
            tile=tile.filter(ImageFilter.GaussianBlur(2))
            piece=row.crop((180*i,0,180*i+180,240)).resize((90,120),LANCZOS)
            tile.alpha_composite(piece,(-9,84-round(60+.45*60*math.cos(angle))))
            if j and i%6!=5:
                tile=tile.filter(ImageFilter.GaussianBlur(j*j*.17))
            atlas.alpha_composite(tile,(i*72,j*112))
    return atlas.resize((12*54,4*84),LANCZOS)


def topple(side):
    atlas=Image.new('RGBA',(5*190,3*135))
    for j in range(15):
        frame=Image.open('out/fall%d_%d.png'%(side,j)).convert('RGBA')
        if side==1:
            r,g,b,a=frame.split()
            frame=Image.merge('RGBA',(r.point(lambda v: 6+.976*v),g.point(lambda v: 8+.968*v),
                                      b.point(lambda v: 13+.949*v),a))
        tile=Image.new('RGBA',frame.size)
        draw=ImageDraw.Draw(tile)
        reach=max(0,min(1,(j-4)/6))
        draw.ellipse((56+reach*100,284,244+reach*322,390),fill=(5,5,10,190))
        tile=tile.filter(ImageFilter.GaussianBlur(13))
        tile.alpha_composite(frame)
        atlas.alpha_composite(tile.resize((190,135),LANCZOS),(j%5*190,j//5*135))
    return atlas


def light():
    im=Image.new('RGBA',(466,466))
    for y in range(466):
        for x in range(466):
            r=math.hypot(x-233,y-233)
            edge=min(1,r/232)
            band=min(1,abs(y-241)/135)
            im.putpixel((x,y),(3,12,18,round(80+85*edge**2+84*band**2)))
    return im.resize((233,233),LANCZOS)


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
    return im


def pack(dst,xml):
    marble=Image.open('out/marble.png').convert('RGBA').resize((540,540),LANCZOS)
    assets={'Marble':marble,'Shade':light(),'Flare':flare()}
    for side,winner in enumerate(['BLACK','WHITE']):
        assets['Sweep'+str(side)]=sweep(1 if side==0 else -1)
        assets['Fall'+str(side)]=topple(side)
        assets['Win'+str(side)]=result(winner)
    for key,img in assets.items():
        img.save(dst/(key+'.png'))
        mode='automaticPalette="false"' if key=='Marble' else 'automaticPalette="false" packingFormat="png"'
        xml.append(f'    <bitmap id="{key}" filename="{key}.png" {mode}/>')
