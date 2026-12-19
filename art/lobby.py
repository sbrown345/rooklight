import math
from PIL import Image, ImageDraw
from finish import lettering, LANCZOS


def menu(title, actions):
    image=Image.new('RGBA',(1398,1398),'#081719')
    photo=Image.open('out/cover.png').convert('RGBA')
    image.alpha_composite(photo,(0,-42 if len(actions)==3 else 0))
    mask=Image.new('L',(466,466))
    for y in range(466):
        for x in range(466):
            r=math.hypot(x-233,y-233)/233
            top=min(1,max(0,(157-y)/82))
            bottom=min(1,max(0,(y-(195 if len(actions)==3 else 232))/108))
            mask.putpixel((x,y),round(248*max(top,bottom,min(1,r**3*.95))))
    veil=Image.new('RGBA',image.size,'#06191c')
    veil.putalpha(mask.resize(image.size,LANCZOS))
    image.alpha_composite(veil)
    draw=ImageDraw.Draw(image)
    gold='#e8bf78'
    for i in range(120):
        a=i*math.pi/60
        def tick(r):return (699+r*math.cos(a),699+r*math.sin(a))
        draw.line([tick(668 if i%5==0 else 678),tick(687)],gold if i%5==0 else '#41635f',3)
    def text(label,y,size,color,font='Arial Bold.ttf',tracking=0):
        glyph=lettering(label,size,tracking,font)
        image.paste(color,(699-glyph.width//2,y*3-glyph.height//2),glyph)
    text(title,73,48 if len(actions)==2 and title=='Rooklight' else 38,'#ffedc1','Georgia.ttf',1)
    for x in [158,245]:
        draw.line((x*3,336,(x+63)*3,336),gold,3)
    draw.polygon([(699,321),(714,336),(699,351),(684,336)],gold)
    for i,label in enumerate(actions):
        y=384-66*(len(actions)-1-i)
        w=108 if i==len(actions)-1 else 122
        rect=((233-w)*3,(y-27)*3,(233+w)*3,(y+27)*3)
        draw.rounded_rectangle(rect,radius=81,fill='#f6ce87' if i==0 else '#0b282a',outline=gold,width=4)
        text(label,y,23,'#0b2426' if i==0 else '#ffe4b7')
    return image.convert('RGB').resize((466,466),LANCZOS)


def pack_menu(dst,xml):
    for name,title,actions in [('Welcome','Rooklight',['Play solo','Two players']),
                               ('Pause','Game paused',['Resume','Undo turn','New game']),
                               ('Resume','Game paused',['Resume','New game'])]:
        menu(title,actions).save(dst/(name+'.png'))
        xml.append(f'    <bitmap id="{name}" filename="{name}.png" automaticPalette="false"/>')
