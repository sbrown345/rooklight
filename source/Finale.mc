import Toybox.Lang;
import Toybox.Math;
import Toybox.Graphics;
import Toybox.WatchUi;

class Finale {
    var frame as Number = 0;
    var king as Number;
    var winnerMove as Number;
    var fromYaw as Float;
    var fromPitch as Float;
    var startX as Number;
    var startY as Number;
    var tiles as BitmapResource;
    var pieces as BufferedBitmap?;
    var backdrop as BufferedBitmap?;
    var matrix as [Float,Float,Float,Float,Float,Float] = [1.0,0.0,0.0,0.0,1.0,0.0];
    var portrait as BitmapResource;
    var fall as BitmapResource;
    var shade as BitmapResource;
    var flare as BitmapResource;
    var result as BitmapResource;
    var restart as BitmapResource;
    var xf as AffineTransform = new AffineTransform();
    var slice as {:bitmapX as Number, :bitmapY as Number, :bitmapWidth as Number,
        :bitmapHeight as Number, :transform as AffineTransform, :filterMode as FilterMode};
    var order as Array<Number> = [];
    var xs as Array<Number> = [];
    var ys as Array<Number> = [];

    function initialize(game as Chess, lastTo as Number, pose as Number, centers as Array<Number>) {
        winnerMove = lastTo;
        king = game.board.indexOf(game.turn*6);
        fromYaw = pose<=16 ? (pose-8)*1.5 : 0.0;
        fromPitch = pose==17 ? 73.0 : pose==18 ? 38.0 : 55.5;
        startX = centers[king];
        startY = centers[64+king];
        for (var i=0; i<64; i++) {
            xs.add(0);
            ys.add(0);
            if (i!=king && game.board[i]!=0) { order.add(i); }
        }
        tiles = WatchUi.loadResource(Rez.Drawables.Marble) as BitmapResource;
        var src = WatchUi.loadResource(king/8<4 ? Rez.Drawables.Sweep1 : Rez.Drawables.Sweep0) as BitmapResource;
        pieces = Graphics.createBufferedBitmap({:width=>src.getWidth(),:height=>src.getHeight()}).get() as BufferedBitmap;
        var dst = (pieces as BufferedBitmap).getDc();
        dst.setColor(Graphics.COLOR_TRANSPARENT,Graphics.COLOR_TRANSPARENT);
        dst.clear();
        dst.drawBitmap(0,0,src);
        flare = WatchUi.loadResource(Rez.Drawables.Flare) as BitmapResource;
        shade = WatchUi.loadResource(Rez.Drawables.Shade) as BitmapResource;
        portrait = WatchUi.loadResource(game.turn>0 ? Rez.Drawables.King0 : Rez.Drawables.King1) as BitmapResource;
        fall = WatchUi.loadResource(game.turn>0 ? Rez.Drawables.Fall0 : Rez.Drawables.Fall1) as BitmapResource;
        restart = WatchUi.loadResource(Rez.Drawables.Restart) as BitmapResource;
        result = WatchUi.loadResource(game.turn>0 ? Rez.Drawables.Win0 : Rez.Drawables.Win1) as BitmapResource;
        slice = {:bitmapX=>0, :bitmapY=>0, :bitmapWidth=>32, :bitmapHeight=>48,
                 :transform=>xf, :filterMode=>Graphics.FILTER_MODE_BILINEAR};
    }

    function actor(dc as Dc, n as Number, x as Number, y as Number, scale as Float, band as Number) as Void {
        var u = (n>0 ? n-1 : 5-n)*32;
        var v = band*48;
        slice[:bitmapX] = u;
        slice[:bitmapY] = v;
        matrix[0] = scale;
        matrix[2] = x-(16+u)*scale;
        matrix[4] = scale;
        matrix[5] = y-(36+v)*scale;
        xf.setMatrix(matrix);
        dc.drawBitmap2(0,0,pieces as BufferedBitmap,slice);
    }

    function scene(dc as Dc, board as Array<Number>) as Void {
        var t = frame<SWEEP_END ? frame.toFloat()/SWEEP_END : 1.0;
        var s = t*t*(3.0-2.0*t);
        var bearing = king/8<4 ? -79.0 : 79.0;
        var yaw = Math.toRadians(fromYaw+(bearing-fromYaw)*s);
        var pitch = Math.toRadians(fromPitch+(33.0-fromPitch)*s);
        var px = 37.0 + 85.0*s;
        var kx = (startX+(159-startX)*s).toNumber();
        var ky = (startY+(267-startY)*s).toNumber();
        var a = Math.cos(yaw).toFloat()*px;
        var b = -Math.sin(yaw).toFloat()*px;
        var c = -b*Math.sin(pitch).toFloat();
        var d = a*Math.sin(pitch).toFloat();
        var file = king%8;
        var rank = king/8;
        var tx = kx-a*(file+1)-b*(rank+1);
        var ty = ky-c*(file+1)-d*(rank+1);
        dc.setColor(0x081719,0x081719);
        dc.clear();
        var unit = tiles.getWidth()/9;
        xf.setMatrix([a/unit,b/unit,tx,c/unit,d/unit,ty]);
        dc.drawBitmap2(0,0,tiles,{:transform=>xf,:filterMode=>Graphics.FILTER_MODE_BILINEAR});
        var count = order.size();
        for (var j=0; j<count; j++) {
            var sq = order[j];
            var col = sq%8-file;
            var row = sq/8-rank;
            xs[sq] = (kx+a*col+b*row).toNumber();
            var y = (ky+c*col+d*row).toNumber();
            ys[sq] = y;
            var p = j;
            while (p>0 && ys[order[p-1]]>y) {
                order[p] = order[p-1];
                p--;
            }
            order[p] = sq;
        }
        if (frame<SWEEP_END/2) {
            var r = (px*0.64).toNumber();
            dc.setColor(0xffcc5c,Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawEllipse(xs[winnerMove],ys[winnerMove],r,(r*Math.sin(pitch)).toNumber());
        }
        var band = (s*SWEEP_INTERVALS+0.5).toNumber();
        for (var j=0; j<count; j++) {
            var sq = order[j];
            var x = xs[sq];
            var y = ys[sq];
            if (x>=-74 && x<540 && y>=-56 && y<640) {
                actor(dc,board[sq],x,y,px*0.0375,band);
            }
        }
        var size = shade.getWidth();
        var shadeRow = shade.getHeight()/size-1;
        if (frame<SWEEP_END) { shadeRow -= SWEEP_END-frame; }
        if (shadeRow>=0) {
            var zoom = 466.0/size;
            xf.setMatrix([zoom,0.0,0.0,0.0,zoom,-466.0*shadeRow]);
            dc.drawBitmap2(0,0,shade,{:bitmapX=>0,:bitmapY=>shadeRow*size,
                :bitmapWidth=>size,:bitmapHeight=>size,:transform=>xf,:filterMode=>Graphics.FILTER_MODE_BILINEAR});
        }
        if (frame<SWEEP_END) {
            var scale = px/60;
            var u = band%5*72;
            var v = band/5*112;
            xf.setMatrix([scale,0.0,kx-(u+36)*scale,0.0,scale,ky-(v+84)*scale]);
            dc.drawBitmap2(0,0,portrait,{:bitmapX=>u,:bitmapY=>v,
                :bitmapWidth=>72,:bitmapHeight=>112,:transform=>xf,:filterMode=>Graphics.FILTER_MODE_BILINEAR});
        }
    }

    function topple(dc as Dc, board as Array<Number>) as Void {
        if (backdrop==null) {
            var image = Graphics.createBufferedBitmap({:width=>466,:height=>466,:colorDepth=>16}).get() as BufferedBitmap;
            scene(image.getDc(),board);
            backdrop = image;
            pieces = null;
        }
        dc.setColor(0x081719,0x081719);
        dc.clear();
        dc.drawBitmap(0,0,backdrop as BufferedBitmap);
        var kx = 159;
        var ky = 267;
        var index = frame-SWEEP_END;
        if (index>LAST_FALL) { index=LAST_FALL; }
        var rect = FALL_RECTS[index];
        slice[:bitmapX]=rect[0];
        slice[:bitmapY]=rect[1];
        slice[:bitmapWidth]=rect[2];
        slice[:bitmapHeight]=rect[3];
        var sx = 304.0/171;
        var sy = 216.0/122;
        xf.setMatrix([sx,0.0,kx-72.0+(rect[4]-rect[0])*sx,
                      0.0,sy,ky-166.0+(rect[5]-rect[1])*sy]);
        dc.drawBitmap2(0,0,fall,slice);
    }

    function victory(dc as Dc, age as Number) as Void {
        if (age<13) {
            var r = 32+age*15;
            dc.drawScaledBitmap(337-r,241-r,r*2,r*2,flare);
        }
        if (age<24) {
            dc.setPenWidth(2);
            for (var i=0; i<48; i++) {
                var angle = i*2.4;
                var speed = 3+i*13%10;
                var dx = Math.cos(angle)*speed;
                var dy = Math.sin(angle)*speed;
                var x = 337+dx*age;
                var y = 241+dy*age+age*age*0.18;
                dc.setColor(i%3==0 ? 0xfff7d4 : 0xffb840,Graphics.COLOR_TRANSPARENT);
                dc.drawLine(x,y,x+dx*0.65,y+dy*0.65);
            }
        }
        if (age>5) {
            var reveal = age-5;
            if (reveal<10) { dc.setClip(233-reveal*24,0,reveal*48,466); }
            dc.drawBitmap(89,32,result);
            dc.drawBitmap(137,376,restart);
            dc.clearClip();
        }
    }

    function draw(dc as Dc, board as Array<Number>) as Void {
        if (frame<SWEEP_END) {
            scene(dc,board);
        } else {
            topple(dc,board);
        }
        if (frame>=IMPACT) { victory(dc,frame-IMPACT); }
        if (frame<CURTAIN) {
            frame++;
            WatchUi.requestUpdate();
        }
    }
}
