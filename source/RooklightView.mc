import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

const FILES = ["a","b","c","d","e","f","g","h"];
const PIECES = ["","Pawn","Knight","Bishop","Rook","Queen","King"];
const FLIGHT = 16;
const EASE = [0,1,4,9,16,23,32,41,50,59,68,77,84,91,96,99,100];
const CAM = [0,0,1,2,4,6,7,8,8,8,7,6,4,2,1,0,0];

class RooklightView extends WatchUi.View {
    var game as Chess = new Chess();
    var selected as Number = -1;
    var legal as Array<Number> = [];
    var target as Number = 8;
    var pose as Number = 8;
    var loaded as Number = -1;
    var base as BitmapResource?;
    var men as BufferedBitmap?;
    var boards as Array<BitmapResource?> = new [17];
    var sheets as Array<BufferedBitmap?> = new [17];
    var warm as Number = 0;
    var labels as BufferedBitmap?;
    var lastTitle as String = "";
    var lastLabel as String = "";
    var rows as Array<Number>;
    var centers as Array<Number>;
    var lastFrom as Number = -1;
    var lastTo as Number = -1;
    var step as Number = FLIGHT;
    var mover as Number = 0;
    var rookFrom as Number = -1;
    var rookTo as Number = -1;
    var inFlight as Array<Number> = [];
    var pending as Number = -1;
    var state as String = "";
    var caption as String = "Tap a piece";
    var slice as {:bitmapX as Number, :bitmapY as Number, :bitmapWidth as Number, :bitmapHeight as Number}
        = {:bitmapX=>0, :bitmapY=>0, :bitmapWidth=>48, :bitmapHeight=>80};

    function initialize() {
        View.initialize();
        rows = ROWS[pose] as Array<Number>;
        centers = CENTERS[pose] as Array<Number>;
    }

    function angle(n as Number) as Void {
        if (step<FLIGHT) { return; }
        target = n;
        WatchUi.requestUpdate();
    }

    function clearSelection() as Void {
        selected = -1;
        pending = -1;
        legal = [];
        WatchUi.requestUpdate();
    }

    function square(i as Number) as String {
        return FILES[i%8] + (8-i/8);
    }

    function tap(x as Number, y as Number) as Void {
        if (step < FLIGHT || pose != target) { return; }
        if (pending >= 0) {
            if (y>=190 && y<276 && x>=65 && x<401) {
                moveTo(pending,5-(x-65)/84);
            }
            return;
        }
        if (!state.equals("") && !state.equals("Check")) {
            if (y>380) {
                game = new Chess();
                state = "";
                lastFrom = -1;
                lastTo = -1;
                caption = "Tap a piece";
                clearSelection();
            }
            return;
        }
        for (var r=0; r<8; r++) {
            var t = rows[2*r+1];
            var b = rows[2*r+3];
            if (y<t || y>=b) { continue; }
            var w = rows[2*r]+(rows[2*r+2]-rows[2*r])*(y-t)/(b-t);
            if (x<233-w || x>=233+w) { break; }
            var i = r*8+(x-233+w)*4/w;
            if (legal.indexOf(i)>=0) {
                if (game.board[selected].abs()==1 && (r==0 || r==7)) {
                    pending = i;
                    WatchUi.requestUpdate();
                } else {
                    moveTo(i,5);
                }
                return;
            }
            if (i!=selected && game.board[i]*game.turn>0) {
                selected = i;
                legal = game.moves(i);
                WatchUi.requestUpdate();
                return;
            }
            break;
        }
        clearSelection();
    }

    function moveTo(i as Number, promote as Number) as Void {
        mover = game.board[selected];
        var capture = game.board[i]!=0 || (mover.abs()==1 && selected%8!=i%8);
        inFlight = game.board.slice(0,null);
        if (!game.play(selected,i,promote)) { return; }
        inFlight[selected] = 0;
        rookFrom = -1;
        if (mover.abs()==6 && (i-selected).abs()==2) {
            rookFrom = i>selected ? selected+3 : selected-4;
            rookTo = (i+selected)/2;
            inFlight[rookFrom] = 0;
        }
        lastFrom = selected;
        lastTo = i;
        caption = square(selected)+(capture ? "  x  " : "  -  ")+square(i);
        state = game.status();
        step = 0;
        clearSelection();
    }

    function mark(dc as Dc, i as Number, ink as Number) as Void {
        var r = i/8*2;
        var hw = (rows[r]+rows[r+2])/16;
        dc.setColor(ink,Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawRectangle(centers[i]-hw+2,rows[r+1]+2,hw*2-4,rows[r+3]-rows[r+1]-4);
    }

    function piece(dc as Dc, n as Number, rank as Number, x as Number, y as Number) as Void {
        var u = (n>0 ? n-1 : 5-n)*48;
        var v = pose<=8 ? 0 : (rank/4)*80;
        slice[:bitmapX]=u;
        slice[:bitmapY]=v;
        dc.drawBitmap2(x-24-u,y-60-v,men as BufferedBitmap,slice);
    }

    var floorMap as BufferedBitmap?;
    var floorSlice as {:bitmapX as Number, :bitmapY as Number, :bitmapWidth as Number, :bitmapHeight as Number}
        = {:bitmapX=>0, :bitmapY=>0, :bitmapWidth=>64, :bitmapHeight=>88};

    function loadFloor() as Void {
        var source = WatchUi.loadResource(Rez.Drawables.Floor) as BitmapResource;
        var map = Graphics.createBufferedBitmap({:width=>source.getWidth(), :height=>source.getHeight()}).get() as BufferedBitmap;
        var dc = map.getDc();
        dc.setColor(Graphics.COLOR_TRANSPARENT,Graphics.COLOR_TRANSPARENT);
        dc.clear();
        dc.drawBitmap(0,0,source);
        floorMap = map;
    }

    function floorEffect(dc as Dc, n as Number, x as Number, y as Number, lift as Number) as Void {
        var u = (n>0 ? n-1 : 5-n)*64;
        var v = ((pose+2)/4)*88;
        floorSlice[:bitmapX] = u;
        if (lift>2) {
            floorSlice[:bitmapY] = 528;
            dc.drawBitmap2(x-30-u,y-32-528+lift,floorMap as BufferedBitmap,floorSlice);
            v = 440;
            x += lift/2;
            y -= lift/3;
        }
        floorSlice[:bitmapY] = v;
        dc.drawBitmap2(x-30-u,y-32-v,floorMap as BufferedBitmap,floorSlice);
    }

    function loadPose(dc as Dc, frame as Number) as Void {
        if (boards[frame]!=null) { return; }
        var board = WatchUi.loadResource(BOARD_IDS[frame]) as BitmapResource;
        boards[frame] = board;
        dc.drawBitmap(0,0,board);
        var src = WatchUi.loadResource(MEN_IDS[frame]) as BitmapResource;
        var buf = Graphics.createBufferedBitmap({:width=>576, :height=>src.getHeight(), :colorDepth=>16}).get() as BufferedBitmap;
        var canvas = buf.getDc();
        canvas.setColor(Graphics.COLOR_TRANSPARENT,Graphics.COLOR_TRANSPARENT);
        canvas.clear();
        canvas.drawBitmap(0,0,src);
        sheets[frame] = buf;
    }

    function onUpdate(dc as Dc) as Void {
        if (step<FLIGHT) {
            step++;
            var peak = target==8 ? 16 : 8;
            pose = target+(peak-target)*CAM[step]/8;
        } else if (pose!=target) { pose += pose<target ? 1 : -1; }
        if (loaded!=pose) {
            loadPose(dc,pose);
            rows = ROWS[pose] as Array<Number>;
            centers = CENTERS[pose] as Array<Number>;
            base = boards[pose];
            men = sheets[pose];
            loaded = pose;
        } else if (warm<17 && step==FLIGHT && selected<0) {
            loadPose(dc,warm);
            warm++;
        }
        if (pose%8==0) { dc.drawBitmap(0,0,base as BitmapResource); }
        else { dc.drawScaledBitmap(0,0,466,466,base as BitmapResource); }
        if (lastTo>=0) {
            mark(dc,lastFrom,0xc29048);
            mark(dc,lastTo,0xe5b458);
        }
        if (selected>=0) { mark(dc,selected,0xffed7a); }
        if (floorMap==null) { loadFloor(); }
        dc.setClip(0,rows[1],466,rows[17]-rows[1]);
        var flying = step<FLIGHT;
        var visible = flying ? inFlight : game.board;
        var a = EASE[step];
        var mx = flying ? centers[lastFrom]+(centers[lastTo]-centers[lastFrom])*a/100 : 0;
        var my = flying ? centers[64+lastFrom/8]+(centers[64+lastTo/8]-centers[64+lastFrom/8])*a/100 : 0;
        var castling = flying && rookFrom>=0;
        var rx = castling ? centers[rookFrom]+(centers[rookTo]-centers[rookFrom])*a/100 : 0;
        var lift = (mover.abs()==2 ? 48 : 20)*step*(FLIGHT-step)/64;
        for (var i=0; i<64; i++) {
            var n = visible[i];
            if (n!=0) { floorEffect(dc,n,centers[i],centers[64+i/8],selected==i ? 5 : 0); }
        }
        if (castling) { floorEffect(dc,game.board[rookTo],rx,my,0); }
        if (flying) { floorEffect(dc,mover,mx,my,lift); }
        dc.clearClip();
        for (var i=0; i<64; i++) {
            var n = visible[i];
            if (n!=0) { piece(dc,n,i/8,centers[i],centers[64+i/8]-(selected==i ? 5 : 0)); }
        }
        if (castling) { piece(dc,game.board[rookTo],rookTo/8,rx,my); }
        if (flying) { piece(dc,mover,lastTo/8,mx,my-lift); }
        for (var k=0; k<legal.size(); k++) {
            var sq = legal[k];
            if (game.board[sq]!=0) {
                mark(dc,sq,0xff5938);
            } else {
                dc.setColor(0x143532,Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(centers[sq],centers[64+sq/8],8);
                dc.setColor(0xffdf73,Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(centers[sq],centers[64+sq/8],5);
            }
        }
        var turn = (flying ? -game.turn : game.turn)>0 ? "White" : "Black";
        var title = flying || state.equals("") ? turn : (state.equals("Check") ? turn+" in check" : state);
        var label = selected<0 ? caption : PIECES[game.board[selected].abs()]+"  "+square(selected);
        if (!flying && !state.equals("") && !state.equals("Check")) { label = "New game"; }
        if (!lastTitle.equals(title) || !lastLabel.equals(label)) {
            if (labels==null) {
                labels = Graphics.createBufferedBitmap({:width=>256,:height=>100}).get() as BufferedBitmap;
            }
            var text = (labels as BufferedBitmap).getDc();
            text.setColor(Graphics.COLOR_TRANSPARENT,Graphics.COLOR_TRANSPARENT);
            text.clear();
            text.setColor(0xffe7b5,Graphics.COLOR_TRANSPARENT);
            text.drawText(128,0,Graphics.FONT_SMALL,title,Graphics.TEXT_JUSTIFY_CENTER);
            text.setColor(0xe0b976,Graphics.COLOR_TRANSPARENT);
            text.drawText(128,55,Graphics.FONT_XTINY,label,Graphics.TEXT_JUSTIFY_CENTER);
            lastTitle = title;
            lastLabel = label;
        }
        dc.setClip(105,29,256,55);
        dc.drawBitmap(105,29,labels as BufferedBitmap);
        dc.setClip(105,399,256,45);
        dc.drawBitmap(105,344,labels as BufferedBitmap);
        dc.clearClip();
        if (warm<17) {
            dc.setColor(0xe0b976,Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(191,439,5*(warm+1),2);
        }
        if (pending>=0) {
            dc.setColor(0x102826,Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(65,190,336,86,18);
            for (var j=0; j<4; j++) { piece(dc,(5-j)*game.turn,4,107+j*84,246); }
        }
        if (pose!=target || step<FLIGHT || (warm<17 && selected<0)) { WatchUi.requestUpdate(); }
    }
}
