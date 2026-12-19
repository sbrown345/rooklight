import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

class Spotlight {
    var image as BufferedBitmap;
    var flare as BitmapResource;
    var xf as AffineTransform = new AffineTransform();
    var frame as Number = 0;
    var impact as Number;
    var duration as Number;
    var promotion as Boolean;
    var label as BufferedBitmap;
    var pose as Number = -1;
    var zoom as Float = 1.0;
    var tx as Float = 0.0;
    var ty as Float = 0.0;
    var travel as Number = 0;

    function initialize(promoting as Boolean, queenTaken as Boolean, pieceName as String) {
        promotion = promoting;
        impact = promoting ? 28 : 18;
        duration = impact+14;
        var title = promoting ? "New "+pieceName : (queenTaken ? "Queen taken" : "Capture");
        label = Graphics.createBufferedBitmap({:width=>234,:height=>48}).get() as BufferedBitmap;
        var text = label.getDc();
        text.setColor(0x0a2224,Graphics.COLOR_TRANSPARENT);
        text.clear();
        text.fillRoundedRectangle(0,0,234,48,24);
        text.setColor(0xffdf9b,Graphics.COLOR_TRANSPARENT);
        text.drawText(117,5,Graphics.FONT_XTINY,title,Graphics.TEXT_JUSTIFY_CENTER);
        image = Graphics.createBufferedBitmap({:width=>466,:height=>466,:colorDepth=>16}).get() as BufferedBitmap;
        flare = WatchUi.loadResource(Rez.Drawables.Flare) as BitmapResource;
    }

    function advance() as Number {
        frame++;
        if (frame>=duration) { return FLIGHT; }
        var n = frame<impact ? frame : impact;
        travel = 1000*n*n*(3*impact-2*n)/(impact*impact*impact);
        return n<impact ? n*FLIGHT/impact : FLIGHT-1;
    }

    function layer(dc as Dc, atlas as BufferedBitmap, u as Number, v as Number,
                   w as Number, h as Number, x as Number, y as Number) as Void {
        xf.setMatrix([zoom,0.0,tx+(x-u)*zoom,0.0,zoom,ty+(y-v)*zoom]);
        dc.drawBitmap2(0,0,atlas,{:bitmapX=>u,:bitmapY=>v,:bitmapWidth=>w,:bitmapHeight=>h,
            :transform=>xf,:filterMode=>Graphics.FILTER_MODE_BILINEAR});
    }

    function show(dc as Dc, view as RooklightView, x as Number, y as Number) as Void {
        var age = frame-impact;
        var t = age<0 ? frame.toFloat()/impact : 1.0-age.toFloat()/14;
        var ease = t*t*(3-2*t);
        zoom = 1.0+(promotion ? 1.18 : 0.85)*ease;
        var cx = 233+((x-233)*(1-ease)).toNumber();
        var cy = 249+((y-249)*(1-ease)).toNumber();
        dc.setColor(0x081719,0x081719);
        dc.clear();
        tx = cx-x*zoom;
        ty = cy-y*zoom;
        xf.setMatrix([zoom,0.0,tx,0.0,zoom,ty]);
        dc.drawBitmap2(0,0,image,{:transform=>xf,:filterMode=>Graphics.FILTER_MODE_BILINEAR});
        if (age<0) {
            var n = view.mover;
            var col = n>0 ? n-1 : 5-n;
            var mx = view.centers[view.lastFrom]+(x-view.centers[view.lastFrom])*travel/1000;
            var my = view.centers[64+view.lastFrom]+(y-view.centers[64+view.lastFrom])*travel/1000;
            var lift = 4*(promotion ? 24 : 17)*frame*(impact-frame)/(impact*impact);
            var floorMap = view.floorMap as BufferedBitmap;
            var band = pose==17 ? 0 : pose==18 ? 2 : 1;
            layer(dc,floorMap,col*64,352+64*band,64,64,mx-30,my-16+lift);
            layer(dc,floorMap,col*64,264,64,88,mx-30+lift/2,my-32+lift/3);
            var row = pose==18 ? view.lastTo/32 : 0;
            layer(dc,view.men as BufferedBitmap,col*48,row*80,48,80,mx-24,my-lift-60);
        }
        if (age>=-3 && age<10) {
            var r = age<0 ? 47+age*13 : 47+age*9;
            dc.drawScaledBitmap(cx-r,cy-r-24,2*r,2*r,flare);
        }
        if (age>=0) {
            dc.setColor(0xffce73,Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            for (var i=0; i<22; i++) {
                var a = i*2.4;
                var radius = (3+i%8)*age;
                var dx = Math.cos(a);
                var dy = Math.sin(a);
                var sx = cx+dx*radius;
                var sy = cy+dy*radius-20+age*age*0.16;
                dc.drawLine(sx,sy,sx+dx*4,sy+dy*4);
            }
        }
        if (age>=-6 && age<10) {
            dc.drawBitmap(116,51,label);
        }
    }
}
