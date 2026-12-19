import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

const FILES = ["a","b","c","d","e","f","g","h"];
const PIECES = ["","Pawn","Knight","Bishop","Rook","Queen","King"];
const EASE = [0,3,12,25,41,59,75,88,97,100];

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
    var lastFrom as Number = -1;
    var lastTo as Number = -1;
    var step as Number = 9;
    var pending as Number = -1;
    var state as String = "";
    var caption as String = "Tap a piece";
    var slice as {:bitmapX as Number, :bitmapY as Number, :bitmapWidth as Number, :bitmapHeight as Number}
        = {:bitmapX=>0, :bitmapY=>0, :bitmapWidth=>48, :bitmapHeight=>80};

    function initialize() {
        View.initialize();
        rows = ROWS[pose] as Array<Number>;
    }

    function angle(n as Number) as Void {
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
        if (step < 9 || pose != target) { return; }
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
        var capture = game.board[i]!=0 || (game.board[selected].abs()==1 && selected%8!=i%8);
        if (!game.play(selected,i,promote)) { return; }
        lastFrom = selected;
        lastTo = i;
        caption = square(selected)+(capture ? "  x  " : "  -  ")+square(i);
        state = game.status();
        step = 0;
        clearSelection();
    }

    function cx(i as Number) as Number {
        var r = i/8*2;
        return 233+(rows[r]+rows[r+2])*(2*(i%8)-7)/16;
    }

    function cy(i as Number) as Number {
        var r = i/8*2;
        return (rows[r+1]+rows[r+3])/2;
    }

    function mark(dc as Dc, i as Number, ink as Number) as Void {
        var r = i/8*2;
        var hw = (rows[r]+rows[r+2])/16;
        dc.setColor(ink,Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawRectangle(cx(i)-hw+2,rows[r+1]+2,hw*2-4,rows[r+3]-rows[r+1]-4);
    }

    function piece(dc as Dc, n as Number, rank as Number, x as Number, y as Number) as Void {
        var u = (n>0 ? n-1 : 5-n)*48;
        var v = pose<=8 ? 0 : (rank/4)*80;
        slice[:bitmapX]=u;
        slice[:bitmapY]=v;
        dc.drawBitmap2(x-24-u,y-60-v,men as BufferedBitmap,slice);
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
        if (pose!=target) { pose += pose<target ? 1 : -1; }
        if (loaded!=pose) {
            loadPose(dc,pose);
            rows = ROWS[pose] as Array<Number>;
            base = boards[pose];
            men = sheets[pose];
            loaded = pose;
        } else if (warm<17 && step==9 && selected<0) {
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
        for (var i=0; i<64; i++) {
            var n = game.board[i];
            if (n!=0 && (step==9 || i!=lastTo)) {
                piece(dc,n,i/8,cx(i),cy(i)-(selected==i ? 5 : 0));
            }
        }
        for (var k=0; k<legal.size(); k++) {
            var sq = legal[k];
            if (game.board[sq]!=0) {
                mark(dc,sq,0xff5938);
            } else {
                dc.setColor(0x143532,Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(cx(sq),cy(sq),8);
                dc.setColor(0xffdf73,Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(cx(sq),cy(sq),5);
            }
        }
        if (step<9) {
            step++;
            var a = EASE[step];
            var x = cx(lastFrom)+(cx(lastTo)-cx(lastFrom))*a/100;
            var y = cy(lastFrom)+(cy(lastTo)-cy(lastFrom))*a/100;
            piece(dc,game.board[lastTo],lastTo/8,x,y-a*(100-a)/240);
        }
        var turn = game.turn>0 ? "White" : "Black";
        var title = state.equals("") ? turn : (state.equals("Check") ? turn+" in check" : state);
        var label = selected<0 ? caption : PIECES[game.board[selected].abs()]+"  "+square(selected);
        if (!state.equals("") && !state.equals("Check")) { label = "New game"; }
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
        if (pose!=target || step<9 || (warm<17 && selected<0)) { WatchUi.requestUpdate(); }
    }
}
