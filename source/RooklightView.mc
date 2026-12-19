import Toybox.Application;
import Toybox.System;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

const FILES = ["a","b","c","d","e","f","g","h"];
const PIECES = ["","Pawn","Knight","Bishop","Rook","Queen","King"];
const BOARD = 0;
const WELCOME = 1;
const PAUSED = 2;
const SLOT = "match-1";
const FLIGHT = 16;
const EASE = [0,1,4,9,16,23,32,41,50,59,68,77,84,91,96,99,100];
const EDGES = [0,2,20,18,0];

class RooklightView extends WatchUi.View {
    var page as Number = WELCOME;
    var solo as Boolean = false;
    var bot as Bot?;
    var thinking as BufferedBitmap?;
    var undo as Array<Application.Storage.ValueType>?;
    var spotlight as Spotlight?;
    var finale as Finale?;
    var game as Chess = new Chess();
    var selected as Number = -1;
    var legal as Array<Number> = [];
    var orbit as Boolean = false;
    var departure as Number = 8;
    var target as Number = 8;
    var pose as Number = 8;
    var loaded as Number = -1;
    var base as BitmapResource?;
    var dial as BitmapResource?;
    var men as BufferedBitmap?;
    var boards as Array<BitmapResource?> = new [19];
    var sheets as Array<BufferedBitmap?> = new [19];
    var warm as Number = 0;
    var labels as BufferedBitmap?;
    var lastTitle as String = "";
    var lastLabel as String = "";
    var corners as Array<Number>;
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
        corners = CORNERS[pose] as Array<Number>;
        centers = CENTERS[pose] as Array<Number>;
    }

    function snapshot() as Array<Application.Storage.ValueType> {
        return [game.board.slice(0,null),game.turn,game.castle,game.ep,game.half,
                game.hist.slice(0,null),lastFrom,lastTo,caption,state,solo];
    }

    function restore(data as Array<Application.Storage.ValueType>) as Void {
        game.board = data[0] as Array<Number>;
        game.turn = data[1] as Number;
        game.castle = data[2] as Number;
        game.ep = data[3] as Number;
        game.half = data[4] as Number;
        game.hist = data[5] as Array<String>;
        lastFrom = data[6] as Number;
        lastTo = data[7] as Number;
        caption = data[8] as String;
        state = data[9] as String;
        solo = data[10] as Boolean;
        bot = null;
        thinking = null;
        undo = null;
        page = PAUSED;
    }

    function over() as Boolean {
        return !state.equals("") && !state.equals("Check");
    }

    function save() as Void {
        if (lastTo<0 || over()) {
            Application.Storage.deleteValue(SLOT);
        } else {
            Application.Storage.setValue(SLOT,[snapshot(),undo]);
        }
    }

    function start(single as Boolean) as Void {
        solo = single;
        page = BOARD;
        game = new Chess();
        undo = null;
        bot = null;
        thinking = null;
        finale = null;
        state = "";
        lastFrom = -1;
        lastTo = -1;
        caption = "Tap a piece";
        clearSelection();
        save();
    }

    function resume() as Void {
        page = BOARD;
        if (solo && game.turn<0 && bot==null) {
            bot = new Bot(game,System.getTimer());
        }
        WatchUi.requestUpdate();
    }

    function menuTap(x as Number, y as Number) as Void {
        if (x<111 || x>355) { return; }
        if (page==WELCOME) {
            if (y>=289 && y<=347) { start(true); }
            if (y>=355 && y<=413) { start(false); }
        } else if (y>=355 && y<=413) {
            page = WELCOME;
            WatchUi.requestUpdate();
        } else if (y>=289 && y<=347) {
            var previous = undo;
            if (previous!=null) {
                restore(previous);
                save();
            }
            resume();
        } else if (undo!=null && y>=223 && y<=281) {
            resume();
        }
    }

    function back() as Boolean {
        if (page==PAUSED) { return false; }
        if (page==WELCOME) {
            if (lastTo<0 || over()) { return false; }
            page = PAUSED;
        } else if (skipFinale()) {
            return true;
        } else if (step<FLIGHT) {
            return true;
        } else if (selected>=0) {
            clearSelection();
        } else {
            page = over() ? WELCOME : PAUSED;
        }
        WatchUi.requestUpdate();
        return true;
    }

    function camera(frame as Number, follow as Boolean) as Void {
        if (page!=BOARD || step<FLIGHT || skipFinale() || finale!=null || pending>=0 || bot!=null) { return; }
        orbit = follow;
        target = frame;
        caption = follow ? "Orbit" : "Fixed";
        WatchUi.requestUpdate();
    }

    function side(x as Number, y as Number, a as Number, b as Number) as Number {
        return (corners[b]-corners[a])*(y-corners[a+1]) - (corners[b+1]-corners[a+1])*(x-corners[a]);
    }

    function squareAt(x as Number, y as Number) as Number {
        var row = -1;
        var col = -1;
        for (var k=0; k<=8; k++) {
            if (side(x,y,k*18,k*18+16)>=0) { row = k; }
            if (side(x,y,k*2,k*2+144)<=0) { col = k; }
        }
        return row<0 || col<0 || row>=8 || col>=8 ? -1 : row*8+col;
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

    function skipFinale() as Boolean {
        var closeup = spotlight;
        if (closeup!=null) {
            closeup.frame = closeup.duration-1;
            WatchUi.requestUpdate();
            return true;
        }
        var shot = finale;
        if (shot==null || shot.frame>=CURTAIN) { return false; }
        shot.frame = CURTAIN;
        WatchUi.requestUpdate();
        return true;
    }

    function tap(x as Number, y as Number) as Void {
        if (page!=BOARD) { menuTap(x,y); return; }
        if (skipFinale() || step<FLIGHT || pose!=target || bot!=null) { return; }
        if (pending >= 0) {
            if (y>=190 && y<276 && x>=65 && x<401) {
                moveTo(pending,5-(x-65)/84);
            }
            return;
        }
        if (over()) {
            if (y>380) { start(solo); }
            return;
        }
        if (y>406 && selected<0) { back(); return; }
        var i = squareAt(x,y);
        if (i>=0) {
            if (legal.indexOf(i)>=0) {
                if (game.board[selected].abs()==1 && (i<8 || i>=56)) {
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
        }
        clearSelection();
    }

    function moveTo(i as Number, promote as Number) as Void {
        mover = game.board[selected];
        var capture = game.board[i]!=0 || (mover.abs()==1 && selected%8!=i%8);
        inFlight = game.board.slice(0,null);
        if (!solo || game.turn>0) { undo = snapshot(); }
        if (!game.play(selected,i,promote)) { return; }
        inFlight[selected] = 0;
        rookFrom = -1;
        if (mover.abs()==6 && (i-selected).abs()==2) {
            rookFrom = i>selected ? selected+3 : selected-4;
            rookTo = (i+selected)/2;
            inFlight[rookFrom] = 0;
        }
        departure = pose;
        if (orbit) {
            if (i%8<3 && pose>0) { target = pose-8; }
            if (i%8>4 && pose<16) { target = pose+8; }
        }
        lastFrom = selected;
        lastTo = i;
        caption = square(selected)+(capture ? "  x  " : "  -  ")+square(i);
        state = game.status();
        var promoting = mover.abs()==1 && (i<8 || i>=56);
        var queenTaken = inFlight[i].abs()==5;
        if (!state.equals("Checkmate") && (promoting || queenTaken || (capture && mover.abs()==5))) {
            spotlight = new Spotlight(promoting,queenTaken,PIECES[promote]);
        }
        save();
        if (solo && game.turn<0 && !over()) { bot = new Bot(game,System.getTimer()); }
        step = 0;
        clearSelection();
    }

    function mark(dc as Dc, i as Number, ink as Number) as Void {
        var corner = (i+i/8)*2;
        dc.setColor(ink,Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        for (var k=0; k<4; k++) {
            var a = corner+EDGES[k];
            var b = corner+EDGES[k+1];
            dc.drawLine(corners[a],corners[a+1],corners[b],corners[b+1]);
        }
    }

    function piece(dc as Dc, n as Number, rank as Number, x as Number, y as Number) as Void {
        var u = (n>0 ? n-1 : 5-n)*48;
        var v = pose==18 ? (rank/4)*80 : 0;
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
        var band = pose==17 ? 0 : pose==18 ? 2 : 1;
        var v = band*88;
        floorSlice[:bitmapX] = u;
        if (lift>2) {
            var mirror = 352+band*64;
            floorSlice[:bitmapY] = mirror;
            floorSlice[:bitmapHeight] = 64;
            dc.drawBitmap2(x-30-u,y-16-mirror+lift,floorMap as BufferedBitmap,floorSlice);
            floorSlice[:bitmapHeight] = 88;
            v = 264;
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
        if (page!=BOARD) {
            var image = page==WELCOME ? Rez.Drawables.Welcome :
                (undo==null ? Rez.Drawables.Resume : Rez.Drawables.Pause);
            dc.drawBitmap(0,0,WatchUi.loadResource(image) as BitmapResource);
            return;
        }
        if (step==FLIGHT && state.equals("Checkmate")) {
            if (finale==null) {
                sheets = new [19];
                boards = new [19];
                sheets[pose] = men;
                boards[pose] = base;
                warm = 0;
                finale = new Finale(game,lastTo,pose,centers);
            }
            (finale as Finale).draw(dc,game.board);
            return;
        }
        var opponent = bot;
        if (opponent!=null && step==FLIGHT && opponent.advance()) {
            bot = null;
            thinking = null;
            if (opponent.from>=0) {
                selected = opponent.from;
                moveTo(opponent.to,opponent.promotion);
            }
        }
        var shot = spotlight;
        if (step<FLIGHT) {
            step = shot==null ? step+1 : shot.advance();
            if (step==FLIGHT) { spotlight = null; shot = null; }
            pose = departure+(target-departure)*(EASE[step]+6)/100;
        } else { pose = target; }
        if (loaded!=pose) {
            loadPose(dc,pose);
            corners = CORNERS[pose] as Array<Number>;
            centers = CENTERS[pose] as Array<Number>;
            base = boards[pose];
            men = sheets[pose];
            loaded = pose;
        } else if (orbit && warm<17 && step==FLIGHT && selected<0) {
            loadPose(dc,warm);
            warm++;
        }
        if (bot!=null && step==FLIGHT) {
            if (thinking==null) {
                var still = Graphics.createBufferedBitmap({:width=>466,:height=>466,:colorDepth=>16}).get() as BufferedBitmap;
                drawBoard(still.getDc(),null);
                thinking = still;
            }
            dc.drawBitmap(0,0,thinking as BufferedBitmap);
            dc.setColor(0x345353,Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(183,80,100,3);
            dc.setColor(0xffd683,Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(183,80,(bot as Bot).percent(),3);
        } else if (shot==null) {
            drawBoard(dc,null);
        } else {
            if (shot.pose!=pose || shot.frame==shot.impact) {
                shot.pose = pose;
                drawBoard(shot.image.getDc(),shot);
            }
            shot.show(dc,self,centers[lastTo],centers[64+lastTo]);
        }
        if (bot!=null || pose!=target || step<FLIGHT || state.equals("Checkmate") || (orbit && warm<17 && selected<0)) { WatchUi.requestUpdate(); }
    }

    function drawBoard(dc as Dc, shot as Spotlight?) as Void {
        if (pose<=16) {
            if (dial==null) { dial = WatchUi.loadResource(Rez.Drawables.Dial) as BitmapResource; }
            dc.drawBitmap(0,0,dial as BitmapResource);
            dc.drawBitmap(33,61,base as BitmapResource);
        } else {
            dc.drawBitmap(0,0,base as BitmapResource);
        }
        if (lastTo>=0) {
            mark(dc,lastFrom,0xc29048);
            mark(dc,lastTo,0xe5b458);
        }
        if (selected>=0) { mark(dc,selected,0xffed7a); }
        if (floorMap==null) { loadFloor(); }
        var top = corners[1]<corners[17] ? corners[1] : corners[17];
        var bottom = corners[145]>corners[161] ? corners[145] : corners[161];
        dc.setClip(0,top,466,bottom-top);
        var flying = step<FLIGHT;
        var visible = flying && (shot==null || shot.frame<shot.impact) ? inFlight : game.board;
        if (shot!=null) { flying = false; }
        var a = EASE[step];
        var mx = flying ? centers[lastFrom]+(centers[lastTo]-centers[lastFrom])*a/100 : 0;
        var my = flying ? centers[64+lastFrom]+(centers[64+lastTo]-centers[64+lastFrom])*a/100 : 0;
        var castling = flying && rookFrom>=0;
        var rx = castling ? centers[rookFrom]+(centers[rookTo]-centers[rookFrom])*a/100 : 0;
        var ry = castling ? centers[64+rookFrom]+(centers[64+rookTo]-centers[64+rookFrom])*a/100 : 0;
        var lift = (mover.abs()==2 ? 28 : castling ? 18 : 6)*step*(FLIGHT-step)/64;
        for (var i=0; i<64; i++) {
            var n = visible[i];
            if (n!=0) { floorEffect(dc,n,centers[i],centers[64+i],selected==i ? 5 : 0); }
        }
        if (castling) { floorEffect(dc,game.board[rookTo],rx,ry,0); }
        if (flying) { floorEffect(dc,mover,mx,my,lift); }
        dc.clearClip();
        var order = DRAW_ORDER[pose];
        for (var j=0; j<64; j++) {
            var i = order[j];
            var n = visible[i];
            if (n!=0) { piece(dc,n,i/8,centers[i],centers[64+i]-(selected==i ? 5 : 0)); }
        }
        if (castling) { piece(dc,game.board[rookTo],rookTo/8,rx,ry); }
        if (flying) { piece(dc,mover,lastTo/8,mx,my-lift); }
        if (shot!=null) { return; }
        for (var k=0; k<legal.size(); k++) {
            var sq = legal[k];
            if (game.board[sq]!=0) {
                mark(dc,sq,0xff5938);
            } else {
                dc.setColor(0x143532,Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(centers[sq],centers[64+sq],8);
                dc.setColor(0xffdf73,Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(centers[sq],centers[64+sq],5);
            }
        }
        var turn = (flying ? -game.turn : game.turn)>0 ? "White" : "Black";
        var title = flying || state.equals("") ? turn : (state.equals("Check") ? turn+" in check" : state);
        if (solo && !over()) {
            title = turn.equals("White") ? (state.equals("Check") && !flying ? "In check" : "Your move") :
                (flying ? "Watch" : "Thinking");
        }
        var label = selected<0 ? caption : PIECES[game.board[selected].abs()]+"  "+square(selected);
        if (!flying && (state.equals("Draw") || state.equals("Stalemate"))) { label = "New game"; }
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
        if (orbit && warm<17) {
            dc.setColor(0xe0b976,Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(191,439,5*(warm+1),2);
        }
        if (pending>=0) {
            dc.setColor(0x102826,Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(65,190,336,86,18);
            for (var j=0; j<4; j++) { piece(dc,(5-j)*game.turn,4,107+j*84,246); }
        }
    }
}
