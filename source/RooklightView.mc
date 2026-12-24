import Toybox.Application;
import Toybox.Ant;
import Toybox.System;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

const FILES = ["a","b","c","d","e","f","g","h"];
const PIECES = ["","Pawn","Knight","Bishop","Rook","Queen","King"];
const BOARD = 0;
const WELCOME = 1;
const PAUSED = 2;
const SETUP = 3;
const WAITING = 4;
const DISCONNECTED = 5;
const SLOT = "match-1";
const FLIGHT = 16;
const EASE = [0,1,4,9,16,23,32,41,50,59,68,77,84,91,96,99,100];
const EDGES = [0,2,20,18,0];
const ZOOM_PICK = 2.5;
const ZOOM_MIN = 1.65;
const TAP_RADIUS_SQ = 3364;
const NEAR_DEST_SQ = 3136;
const ZOOM_SNAP_SQ = 2916;

class RooklightView extends WatchUi.View {
    var page as Number = WELCOME;
    var table as Number = 1;
    var link as ChessChannel?;
    var solo as Boolean = false;
    var bot as Bot?;
    var thinking as BufferedBitmap?;
    var undo as Array<Application.Storage.ValueType>?;
    var spotlight as Spotlight?;
    var finale as Finale?;
    var game as Chess = new Chess();
    var selected as Number = -1;
    var legal as Array<Number> = [];
    var movables as Array<Number>?;
    var zoom as Float = 1.0;
    var zoomX as Number = 233;
    var zoomY as Number = 233;
    var zoomBuf as BufferedBitmap?;
    var zoomHud as BufferedBitmap?;
    var zoomHudTop as String = "";
    var zoomNote as String = "";
    var zoomXf as AffineTransform = new AffineTransform();
    var zoomDirty as Boolean = true;
    var cursor as Number = -1;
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
    var cover as BitmapResource?;
    var coverId as ResourceId?;
    var captured as Boolean = false;
    var landed as Boolean = true;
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

    function loadSaved() as Void {
        var saved = Application.Storage.getValue(SLOT);
        if (saved instanceof Array && saved.size()==2) {
            restore(saved[0] as Array<Application.Storage.ValueType>);
            undo = saved[1] as Array<Application.Storage.ValueType>?;
        }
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
        movables = null;
        resetZoom();
        page = PAUSED;
    }

    function over() as Boolean {
        return !state.equals("") && !state.equals("Check");
    }

    function save() as Void {
        if (link!=null) { return; }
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
        movables = null;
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

    function pair(side as Number) as Void {
        try {
            var radio = new ChessChannel(self,side,table);
            if (radio.connect()) {
                link = radio;
                page = WAITING;
            } else {
                page = DISCONNECTED;
            }
        } catch (e instanceof Ant.UnableToAcquireChannelException) {
            page = DISCONNECTED;
        }
        WatchUi.requestUpdate();
    }

    function stopRadio() as Void {
        var radio = link;
        if (radio!=null) { radio.stop(); }
    }

    function onHide() as Void {
        if (link!=null) {
            stopRadio();
            disconnected();
        }
    }

    function disconnected() as Void {
        if (page==BOARD && over()) { return; }
        page = DISCONNECTED;
        WatchUi.requestUpdate();
    }

    function leaveTable() as Void {
        stopRadio();
        if (link!=null) {
            link = null;
            step = FLIGHT;
            spotlight = null;
            finale = null;
            clearSelection();
            lastFrom = -1;
            lastTo = -1;
            undo = null;
            state = "";
            loadSaved();
        }
        page = SETUP;
        WatchUi.requestUpdate();
    }

    function setupTap(x as Number, y as Number) as Void {
        if (y>=208 && y<=268) {
            if (x>=80 && x<=150) { table = table==1 ? 9 : table-1; }
            if (x>=316 && x<=386) { table = table%9+1; }
            WatchUi.requestUpdate();
        } else if (x>=93 && x<=373) {
            if (y>=102 && y<=160) { start(false); }
            if (y>=278 && y<=336) { pair(1); }
            if (y>=347 && y<=405) { pair(-1); }
        }
    }

    function menuTap(x as Number, y as Number) as Void {
        if (page==SETUP) { setupTap(x,y); return; }
        if (x<111 || x>355) { return; }
        if (page==WAITING || page==DISCONNECTED) {
            if (y>=367 && y<=423) { leaveTable(); }
            return;
        }
        if (page==WELCOME) {
            if (y>=289 && y<=347) { start(true); }
            if (y>=355 && y<=413) {
                page = SETUP;
                WatchUi.requestUpdate();
            }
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
        if (page==WAITING || page==DISCONNECTED) { leaveTable(); return true; }
        if (page==SETUP) {
            page = WELCOME;
            WatchUi.requestUpdate();
            return true;
        }
        if (page==WELCOME) {
            if (lastTo<0 || over()) { return false; }
            page = PAUSED;
        } else if (skipFinale()) {
            return true;
        } else if (link!=null && !inPicker()) {
            leaveTable();
            return true;
        } else if (step<FLIGHT) {
            return true;
        } else if (selected>=0) {
            clearSelection();
        } else if (zoom>1.0) {
            resetZoom();
        } else {
            page = over() ? WELCOME : PAUSED;
            resetZoom();
        }
        WatchUi.requestUpdate();
        return true;
    }

    function camera(frame as Number, follow as Boolean) as Void {
        if (page!=BOARD || step<FLIGHT || skipFinale() || finale!=null || pending>=0 || bot!=null || inPicker()) { return; }
        orbit = follow;
        target = frame;
        caption = follow ? "Orbit" : "Fixed";
        WatchUi.requestUpdate();
    }

    function inPicker() as Boolean {
        return selected>=0 || zoom>1.0;
    }

    function resetZoom() as Void {
        zoom = 1.0;
        zoomBuf = null;
        zoomHud = null;
        zoomHudTop = "";
        zoomNote = "";
        zoomDirty = true;
        cursor = -1;
    }

    function getMovables() as Array<Number> {
        var cached = movables;
        if (cached!=null) { return cached; }
        var out = [] as Array<Number>;
        for (var i=0; i<64; i++) {
            if (game.board[i]*game.turn>0 && game.moves(i).size()>0) {
                out.add(i);
            }
        }
        movables = out;
        return out;
    }

    function isMovable(sq as Number) as Boolean {
        return sq>=0 && getMovables().indexOf(sq)>=0;
    }

    function toScreenX(bx as Number) as Number {
        return 233 + Math.round((bx - zoomX) * zoom).toNumber();
    }

    function toScreenY(by as Number) as Number {
        return 233 + Math.round((by - zoomY) * zoom).toNumber();
    }

    function toBoardX(sx as Number) as Number {
        return zoomX + Math.round((sx - 233) / zoom).toNumber();
    }

    function toBoardY(sy as Number) as Number {
        return zoomY + Math.round((sy - 233) / zoom).toNumber();
    }

    function enterZoom(bx as Number, by as Number, scale as Float) as Void {
        var minX = centers[0];
        var maxX = minX;
        var minY = centers[64];
        var maxY = minY;
        var bounds = [7, 56, 63];
        for (var k=0; k<3; k++) {
            var sq = bounds[k];
            var cx = centers[sq];
            var cy = centers[64+sq];
            if (cx<minX) { minX = cx; }
            if (cx>maxX) { maxX = cx; }
            if (cy<minY) { minY = cy; }
            if (cy>maxY) { maxY = cy; }
        }
        if (bx<minX) { bx = minX; }
        if (bx>maxX) { bx = maxX; }
        if (by<minY) { by = minY; }
        if (by>maxY) { by = maxY; }
        zoom = scale;
        zoomX = bx;
        zoomY = by;
        zoomNote = "";
        cursor = -1;
        zoomDirty = true;
    }

    function selectPiece(i as Number) as Void {
        selected = i;
        legal = game.moves(i);
        cursor = -1;
        zoomNote = "";
        var minX = centers[i];
        var maxX = minX;
        var minY = centers[64+i];
        var maxY = minY;
        for (var k=0; k<legal.size(); k++) {
            var sq = legal[k];
            var cx = centers[sq];
            var cy = centers[64+sq];
            if (cx<minX) { minX = cx; }
            if (cx>maxX) { maxX = cx; }
            if (cy<minY) { minY = cy; }
            if (cy>maxY) { maxY = cy; }
        }
        var spanX = maxX - minX;
        var spanY = maxY - minY;
        var fit = ZOOM_PICK;
        if (spanX>0) {
            var zx = 280.0 / spanX;
            if (zx<fit) { fit = zx; }
        }
        if (spanY>0) {
            var zy = 230.0 / spanY;
            if (zy<fit) { fit = zy; }
        }
        if (fit>=ZOOM_MIN) {
            enterZoom((minX+maxX)/2, (minY+maxY)/2, fit);
        } else {
            resetZoom();
        }
        WatchUi.requestUpdate();
    }

    function commitMove(i as Number) as Void {
        if (game.board[selected].abs()==1 && (i<8 || i>=56)) {
            resetZoom();
            pending = i;
            WatchUi.requestUpdate();
        } else {
            moveTo(i,5);
        }
    }

    function canPlay() as Boolean {
        var radio = link;
        return page==BOARD && step==FLIGHT && pose==target && bot==null && !over() &&
            (radio==null || (radio.phase==LINKED && radio.side==game.turn));
    }

    function stepCursor(dir as Number) as Void {
        if (!canPlay() || pending>=0) { return; }
        zoomNote = "";
        if (selected>=0) {
            var count = legal.size();
            if (count==0) { return; }
            if (cursor<0) {
                cursor = dir>0 ? 0 : count-1;
            } else {
                cursor = (cursor + dir + count) % count;
            }
            if (zoom>1.0) {
                var sq = legal[cursor];
                var sx = toScreenX(centers[sq]);
                var sy = toScreenY(centers[64+sq]);
                if (sx<76 || sx>390 || sy<86 || sy>380) {
                    zoomX = centers[sq];
                    zoomY = centers[64+sq];
                }
            }
            WatchUi.requestUpdate();
            return;
        }
        if (zoom>1.0) {
            var movs = getMovables();
            var visible = [] as Array<Number>;
            for (var k=0; k<movs.size(); k++) {
                var sq = movs[k];
                var sx = toScreenX(centers[sq]);
                var sy = toScreenY(centers[64+sq]);
                if (sx>=40 && sx<=426 && sy>=64 && sy<=402) {
                    visible.add(sq);
                }
            }
            if (visible.size()==0) { visible = movs; }
            if (visible.size()==0) { return; }
            var idx = visible.indexOf(cursor);
            if (idx<0) {
                idx = dir>0 ? 0 : visible.size()-1;
            } else {
                idx = (idx + dir + visible.size()) % visible.size();
            }
            cursor = visible[idx];
            WatchUi.requestUpdate();
        }
    }

    function confirmCursor() as Void {
        if (!canPlay() || pending>=0) { return; }
        if (selected>=0) {
            if (cursor>=0 && cursor<legal.size()) {
                commitMove(legal[cursor]);
            } else if (legal.size()==1) {
                commitMove(legal[0]);
            } else if (legal.size()>1) {
                cursor = 0;
                WatchUi.requestUpdate();
            }
            return;
        }
        if (zoom>1.0) {
            if (cursor>=0 && isMovable(cursor)) {
                selectPiece(cursor);
            } else {
                stepCursor(1);
            }
        }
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
        resetZoom();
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
        if (skipFinale()) { return; }
        if (step==FLIGHT && over() && y>380) {
            if (link!=null) { leaveTable(); }
            else { start(solo); }
            return;
        }
        if (!canPlay()) { return; }
        if (pending >= 0) {
            if (y>=190 && y<276 && x>=65 && x<401) {
                moveTo(pending,5-(x-65)/84);
            }
            return;
        }
        if (zoom>1.0) {
            tapZoomed(x, y);
            return;
        }
        if (y>406 && selected<0 && link==null) { back(); return; }
        if (selected>=0) {
            tapFullSelected(x, y);
            return;
        }
        tapFullPick(x, y);
    }

    function tapFullPick(x as Number, y as Number) as Void {
        var movs = getMovables();
        var best = -1;
        var bestD2 = TAP_RADIUS_SQ + 1;
        var nearCount = 0;
        for (var k=0; k<movs.size(); k++) {
            var m = movs[k];
            var dx = x - centers[m];
            var dy = y - (centers[64+m] - 8);
            var d2 = dx*dx + dy*dy;
            if (d2<=TAP_RADIUS_SQ) {
                nearCount++;
                if (d2<bestD2) {
                    bestD2 = d2;
                    best = m;
                }
            }
        }
        if (nearCount==1 && best>=0) {
            selectPiece(best);
            return;
        }
        if (nearCount>=2 && best>=0) {
            enterZoom((x+centers[best])/2, (y+centers[64+best])/2, ZOOM_PICK);
            WatchUi.requestUpdate();
            return;
        }
        var i = squareAt(x,y);
        if (i>=0 && game.board[i]*game.turn>0) {
            caption = "No legal moves";
            WatchUi.requestUpdate();
        }
    }

    function tapFullSelected(x as Number, y as Number) as Void {
        var best = -1;
        var bestD2 = TAP_RADIUS_SQ + 1;
        var nearCount = 0;
        for (var k=0; k<legal.size(); k++) {
            var sq = legal[k];
            var dx = x - centers[sq];
            var dy = y - (centers[64+sq] - (game.board[sq]!=0 ? 8 : 0));
            var d2 = dx*dx + dy*dy;
            if (d2<=TAP_RADIUS_SQ) {
                nearCount++;
                if (d2<bestD2) {
                    bestD2 = d2;
                    best = sq;
                }
            }
        }
        if (best>=0) {
            var crowded = nearCount>1;
            if (!crowded) {
                var bx = centers[best];
                var by = centers[64+best];
                for (var k=0; k<legal.size(); k++) {
                    var other = legal[k];
                    if (other==best) { continue; }
                    var odx = bx - centers[other];
                    var ody = by - centers[64+other];
                    if (odx*odx + ody*ody <= NEAR_DEST_SQ) {
                        crowded = true;
                        break;
                    }
                }
            }
            if (crowded) {
                enterZoom(centers[best], centers[64+best], ZOOM_PICK);
                WatchUi.requestUpdate();
            } else {
                commitMove(best);
            }
            return;
        }
        var sq = squareAt(x,y);
        var sq2 = squareAt(x,y+12);
        if (sq==selected || sq2==selected) {
            clearSelection();
            return;
        }
        var movs = getMovables();
        var bestMov = -1;
        var bestMovD2 = TAP_RADIUS_SQ + 1;
        var nearMov = 0;
        for (var k=0; k<movs.size(); k++) {
            var m = movs[k];
            var dx = x - centers[m];
            var dy = y - (centers[64+m] - 8);
            var d2 = dx*dx + dy*dy;
            if (d2<=TAP_RADIUS_SQ) {
                nearMov++;
                if (d2<bestMovD2) {
                    bestMovD2 = d2;
                    bestMov = m;
                }
            }
        }
        if (nearMov==1 && bestMov>=0 && bestMov!=selected) {
            selectPiece(bestMov);
            return;
        }
        if (nearMov>=2 && bestMov>=0) {
            selected = -1;
            legal = [];
            enterZoom((x+centers[bestMov])/2, (y+centers[64+bestMov])/2, ZOOM_PICK);
            WatchUi.requestUpdate();
            return;
        }
        clearSelection();
    }

    function tapZoomed(sx as Number, sy as Number) as Void {
        if (sy>=400) {
            resetZoom();
            WatchUi.requestUpdate();
            return;
        }
        var bx = toBoardX(sx);
        var by = toBoardY(sy);
        var sq = squareAt(bx, by);
        var sq2 = squareAt(bx, by + 14);
        if (selected<0) {
            if (isMovable(sq)) { selectPiece(sq); return; }
            if (isMovable(sq2)) { selectPiece(sq2); return; }
            var movs = getMovables();
            var best = -1;
            var bestD2 = ZOOM_SNAP_SQ + 1;
            for (var k=0; k<movs.size(); k++) {
                var m = movs[k];
                var dx = sx - toScreenX(centers[m]);
                var dy = sy - toScreenY(centers[64+m] - 8);
                var d2 = dx*dx + dy*dy;
                if (d2<bestD2) {
                    bestD2 = d2;
                    best = m;
                }
            }
            if (best>=0) {
                selectPiece(best);
                return;
            }
            if ((sq>=0 && game.board[sq]*game.turn>0) || (sq2>=0 && game.board[sq2]*game.turn>0)) {
                zoomNote = "No legal moves";
                WatchUi.requestUpdate();
            }
            return;
        }
        if (sq>=0 && legal.indexOf(sq)>=0) {
            commitMove(sq);
            return;
        }
        if (sq2>=0 && game.board[sq2]!=0 && legal.indexOf(sq2)>=0) {
            commitMove(sq2);
            return;
        }
        var bestDest = -1;
        var bestDestD2 = ZOOM_SNAP_SQ + 1;
        for (var k=0; k<legal.size(); k++) {
            var d = legal[k];
            var dx = sx - toScreenX(centers[d]);
            var dy = sy - toScreenY(centers[64+d] - (game.board[d]!=0 ? 8 : 0));
            var d2 = dx*dx + dy*dy;
            if (d2<bestDestD2) {
                bestDestD2 = d2;
                bestDest = d;
            }
        }
        if (bestDest>=0 && (sq<0 || game.board[sq]*game.turn<=0)) {
            commitMove(bestDest);
            return;
        }
        if (sq==selected || sq2==selected) {
            clearSelection();
            return;
        }
        if (isMovable(sq)) { selectPiece(sq); return; }
        if (isMovable(sq2)) { selectPiece(sq2); return; }
    }

    function remoteMove(from as Number, to as Number, promotion as Number) as Void {
        var radio = link;
        if (radio==null || radio.phase!=LINKED || radio.side==game.turn || page!=BOARD ||
            step!=FLIGHT || pose!=target || inPicker() || over() || game.moves(from).indexOf(to)<0) { return; }
        selected = from;
        moveTo(to,promotion);
    }

    function moveTo(i as Number, promote as Number) as Void {
        mover = game.board[selected];
        var capture = game.board[i]!=0 || (mover.abs()==1 && selected%8!=i%8);
        inFlight = game.board.slice(0,null);
        if (link==null && (!solo || game.turn>0)) { undo = snapshot(); }
        if (!game.play(selected,i,promote)) { return; }
        var radio = link;
        if (radio!=null) { radio.moved(selected,i,promote); }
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
        captured = capture;
        landed = false;
        caption = square(selected)+(capture ? "  x  " : "  -  ")+square(i);
        state = game.status();
        var promoting = mover.abs()==1 && (i<8 || i>=56);
        var queenTaken = inFlight[i].abs()==5;
        if (!state.equals("Checkmate") && (promoting || queenTaken || (capture && mover.abs()==5))) {
            spotlight = new Spotlight(promoting,queenTaken,PIECES[promote]);
        }
        save();
        if (solo && game.turn<0 && !over()) { bot = new Bot(game,System.getTimer()); }
        movables = null;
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

    function markZoom(dc as Dc, i as Number, ink as Number, width as Number, inset as Number) as Void {
        var corner = (i+i/8)*2;
        var sx = toScreenX(centers[i]);
        var sy = toScreenY(centers[64+i]);
        dc.setColor(ink,Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(width);
        for (var k=0; k<4; k++) {
            var a = corner+EDGES[k];
            var b = corner+EDGES[k+1];
            var ax = toScreenX(corners[a]);
            var ay = toScreenY(corners[a+1]);
            var bx = toScreenX(corners[b]);
            var by = toScreenY(corners[b+1]);
            if (inset>0) {
                ax += ax<sx ? inset : -inset;
                ay += ay<sy ? inset : -inset;
                bx += bx<sx ? inset : -inset;
                by += by<sy ? inset : -inset;
            }
            dc.drawLine(ax,ay,bx,by);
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

    // Decodes one part of the board behind the menu, so the first tap doesn't wait for all of them.
    function loadBoard(dc as Dc) as Boolean {
        if (dial==null) {
            dial = WatchUi.loadResource(Rez.Drawables.Dial) as BitmapResource;
            dc.drawBitmap(0,0,dial as BitmapResource);
        } else if (boards[pose]==null) {
            loadPose(dc,pose);
        } else if (floorMap==null) {
            loadFloor();
        } else {
            return true;
        }
        return false;
    }

    function menuButton(dc as Dc, y as Number, text as String, light as Boolean) as Void {
        dc.setColor(light ? 0xf9cf89 : 0x0c2b2c,Graphics.COLOR_TRANSPARENT);
        var width = page==SETUP ? 280 : 216;
        dc.fillRoundedRectangle(233-width/2,y-29,width,58,29);
        dc.setPenWidth(2);
        dc.setColor(0xf9cf89,Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(233-width/2,y-29,width,58,29);
        dc.setColor(light ? 0x071e21 : 0xffe7b5,Graphics.COLOR_TRANSPARENT);
        dc.drawText(233,y,Graphics.FONT_XTINY,text,Graphics.TEXT_JUSTIFY_CENTER|Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function drawSetup(dc as Dc) as Void {
        if (dial==null) { dial = WatchUi.loadResource(Rez.Drawables.Dial) as BitmapResource; }
        dc.drawBitmap(0,0,dial as BitmapResource);
        var center = Graphics.TEXT_JUSTIFY_CENTER|Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(0xffe7b5,Graphics.COLOR_TRANSPARENT);
        if (page==SETUP) {
            dc.drawText(233,64,Graphics.FONT_SMALL,"Two players",center);
            menuButton(dc,131,"Same watch",false);
            dc.setColor(0xe0b976,Graphics.COLOR_TRANSPARENT);
            dc.drawText(233,188,Graphics.FONT_XTINY,"Match ANT table",center);
            dc.drawText(233,238,Graphics.FONT_SMALL,"Table "+table,center);
            dc.setPenWidth(2);
            for (var x=115; x<=351; x+=236) {
                dc.drawCircle(x,238,27);
                dc.fillRectangle(x-10,236,21,4);
            }
            dc.fillRectangle(349,228,4,21);
            menuButton(dc,307,"Host as White",true);
            menuButton(dc,376,"Join as Black",false);
        } else {
            dc.setClip(0,0,466,283);
            dc.drawBitmap(0,0,WatchUi.loadResource(Rez.Drawables.Welcome) as BitmapResource);
            dc.clearClip();
            var radio = link;
            var status = page==DISCONNECTED ? (radio==null ? "ANT unavailable" : "Disconnected") :
                (radio!=null && radio.side>0 ? "Waiting for Black" : "Looking for White");
            dc.drawText(233,303,Graphics.FONT_XTINY,status,center);
            dc.setColor(0xe0b976,Graphics.COLOR_TRANSPARENT);
            dc.drawText(233,341,Graphics.FONT_XTINY,"ANT table "+table,center);
            menuButton(dc,395,page==WAITING ? "Cancel" : "Back",false);
        }
    }

    function onUpdate(dc as Dc) as Void {
        if (page==SETUP || page==WAITING || page==DISCONNECTED) {
            drawSetup(dc);
            return;
        }
        if (page!=BOARD) {
            var image = page==WELCOME ? Rez.Drawables.Welcome :
                (undo==null ? Rez.Drawables.Resume : Rez.Drawables.Pause);
            var ready = false;
            if (cover==null || coverId!=image) {
                cover = WatchUi.loadResource(image) as BitmapResource;
                coverId = image;
            } else {
                ready = loadBoard(dc);
            }
            dc.drawBitmap(0,0,cover as BitmapResource);
            if (!ready) { WatchUi.requestUpdate(); }
            return;
        }
        cover = null;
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
            if (!landed && (step==FLIGHT || (shot!=null && shot.frame>=shot.impact))) {
                landed = true;
                knock(captured,state);
            }
            if (step==FLIGHT) { spotlight = null; shot = null; }
            pose = departure+(target-departure)*(EASE[step]+6)/100;
            if (canPlay()) { getMovables(); }
        } else { pose = target; }
        if (loaded!=pose) {
            loadPose(dc,pose);
            corners = CORNERS[pose] as Array<Number>;
            centers = CENTERS[pose] as Array<Number>;
            base = boards[pose];
            men = sheets[pose];
            loaded = pose;
            zoomDirty = true;
        } else if (orbit && warm<17 && step==FLIGHT && !inPicker()) {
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
        } else if (shot!=null) {
            if (shot.pose!=pose || shot.frame==shot.impact) {
                shot.pose = pose;
                drawBoard(shot.image.getDc(),shot);
            }
            shot.show(dc,self,centers[lastTo],centers[64+lastTo]);
        } else if (zoom>1.0 && step==FLIGHT && pending<0) {
            drawZoom(dc);
        } else {
            drawBoard(dc,null);
        }
        if (bot!=null || pose!=target || step<FLIGHT || state.equals("Checkmate") || (orbit && warm<17 && !inPicker())) { WatchUi.requestUpdate(); }
    }

    function drawScene(dc as Dc, shot as Spotlight?, showSelected as Boolean) as Void {
        if (pose<=16) {
            if (dial==null) { dial = WatchUi.loadResource(Rez.Drawables.Dial) as BitmapResource; }
            dc.drawBitmap(0,0,dial as BitmapResource);
            dc.drawBitmap(33,61,base as BitmapResource);
        } else {
            dc.drawBitmap(0,0,base as BitmapResource);
        }
        if (showSelected && lastTo>=0) {
            mark(dc,lastFrom,0xc29048);
            mark(dc,lastTo,0xe5b458);
        }
        if (showSelected && selected>=0) { mark(dc,selected,0xffed7a); }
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
    }

    function drawBoard(dc as Dc, shot as Spotlight?) as Void {
        drawScene(dc, shot, true);
        if (shot!=null) { return; }
        for (var k=0; k<legal.size(); k++) {
            var sq = legal[k];
            if (game.board[sq]!=0) {
                mark(dc,sq,k==cursor ? 0xffed7a : 0xff5938);
            } else {
                if (k==cursor) { mark(dc,sq,0xffed7a); }
                dc.setColor(0x143532,Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(centers[sq],centers[64+sq],8);
                dc.setColor(0xffdf73,Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(centers[sq],centers[64+sq],5);
            }
        }
        var turn = (step<FLIGHT ? -game.turn : game.turn)>0 ? "White" : "Black";
        var title = step<FLIGHT || state.equals("") ? turn : (state.equals("Check") ? turn+" in check" : state);
        if (solo && !over()) {
            title = turn.equals("White") ? (state.equals("Check") && step==FLIGHT ? "In check" : "Your move") :
                (step<FLIGHT ? "Watch" : "Thinking");
        }
        var radio = link;
        if (radio!=null && !over() && step==FLIGHT) {
            title = game.turn==radio.side ? (state.equals("Check") ? "In check" : "Your move") : "Their move";
        }
        var label = selected<0 ? caption :
            (cursor>=0 && cursor<legal.size()
                ? square(selected)+(game.board[legal[cursor]]!=0 ? "  x  " : "  -  ")+square(legal[cursor])
                : PIECES[game.board[selected].abs()]+"  "+square(selected));
        if (radio!=null && lastTo<0 && selected<0) {
            label = radio.side>0 ? "You are White" : "You are Black";
        }
        if (step==FLIGHT && (state.equals("Draw") || state.equals("Stalemate"))) { label = "New game"; }
        if (!lastTitle.equals(title) || !lastLabel.equals(label)) {
            if (labels==null) {
                labels = Graphics.createBufferedBitmap({:width=>256,:height=>100}).get() as BufferedBitmap;
            }
            var text = (labels as BufferedBitmap).getDc();
            text.setColor(Graphics.COLOR_TRANSPARENT,Graphics.COLOR_TRANSPARENT);
            text.clear();
            text.setColor(0xffe7b5,Graphics.COLOR_TRANSPARENT);
            var wide = text.getTextWidthInPixels(title,Graphics.FONT_SMALL)>236;
            text.drawText(128,wide ? 8 : 0,wide ? Graphics.FONT_TINY : Graphics.FONT_SMALL,title,Graphics.TEXT_JUSTIFY_CENTER);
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

    function drawZoom(dc as Dc) as Void {
        if (zoomBuf==null) {
            zoomBuf = Graphics.createBufferedBitmap({:width=>466,:height=>466,:colorDepth=>16}).get() as BufferedBitmap;
            zoomDirty = true;
        }
        if (zoomDirty) {
            drawScene((zoomBuf as BufferedBitmap).getDc(), null, false);
            zoomDirty = false;
        }
        dc.setColor(0x081719,0x081719);
        dc.clear();
        zoomXf.setMatrix([zoom,0.0,233.0-zoomX*zoom,0.0,zoom,233.0-zoomY*zoom]);
        dc.drawBitmap2(0,0,zoomBuf as BufferedBitmap,{:transform=>zoomXf,:filterMode=>Graphics.FILTER_MODE_BILINEAR});
        if (lastTo>=0) {
            markZoom(dc,lastFrom,0xc29048,2,1);
            markZoom(dc,lastTo,0xe5b458,2,1);
        }
        if (selected<0) {
            var movs = getMovables();
            for (var k=0; k<movs.size(); k++) {
                var sq = movs[k];
                var sx = toScreenX(centers[sq]);
                var sy = toScreenY(centers[64+sq]);
                if (sx<-70 || sx>536 || sy<-70 || sy>536) { continue; }
                var focused = sq==cursor;
                markZoom(dc, sq, focused ? 0xffed7a : 0xd4a957, focused ? 5 : 3, 3);
            }
        } else {
            markZoom(dc, selected, 0xffed7a, 4, 2);
            var r = zoom>=2.2 ? 25 : 24;
            for (var k=0; k<legal.size(); k++) {
                var sq = legal[k];
                var sx = toScreenX(centers[sq]);
                var sy = toScreenY(centers[64+sq]);
                if (sx<-70 || sx>536 || sy<-70 || sy>536) { continue; }
                var focused = k==cursor;
                if (game.board[sq]!=0) {
                    markZoom(dc, sq, focused ? 0xffed7a : 0xff5938, focused ? 6 : 5, 2);
                } else {
                    if (focused) { markZoom(dc, sq, 0xffed7a, 4, 2); }
                    dc.setColor(0x102826,Graphics.COLOR_TRANSPARENT);
                    dc.fillCircle(sx,sy,r+1);
                    dc.setColor(focused ? 0xffed7a : 0xffdf73,Graphics.COLOR_TRANSPARENT);
                    dc.setPenWidth(focused ? 4 : 3);
                    dc.drawCircle(sx,sy,r);
                    dc.setColor(0xffe7b5,Graphics.COLOR_TRANSPARENT);
                    dc.drawText(sx,sy,Graphics.FONT_XTINY,square(sq),Graphics.TEXT_JUSTIFY_CENTER|Graphics.TEXT_JUSTIFY_VCENTER);
                }
            }
        }
        var topText = !zoomNote.equals("") ? zoomNote :
            (selected<0
                ? (cursor>=0 ? PIECES[game.board[cursor].abs()]+"  "+square(cursor) : "Pick piece")
                : (cursor>=0 && cursor<legal.size()
                    ? square(selected)+(game.board[legal[cursor]]!=0 ? "  x  " : "  -  ")+square(legal[cursor])
                    : PIECES[game.board[selected].abs()]+"  "+square(selected)));
        if (zoomHud==null || !zoomHudTop.equals(topText)) {
            if (zoomHud==null) {
                zoomHud = Graphics.createBufferedBitmap({:width=>208,:height=>88}).get() as BufferedBitmap;
            }
            var hud = (zoomHud as BufferedBitmap).getDc();
            hud.setColor(Graphics.COLOR_TRANSPARENT,Graphics.COLOR_TRANSPARENT);
            hud.clear();
            hud.setColor(0x0a2224,Graphics.COLOR_TRANSPARENT);
            hud.fillRoundedRectangle(2,1,204,42,21);
            hud.fillRoundedRectangle(2,45,204,42,21);
            hud.setColor(0x7c6236,Graphics.COLOR_TRANSPARENT);
            hud.setPenWidth(2);
            hud.drawRoundedRectangle(2,1,204,42,21);
            hud.drawRoundedRectangle(2,45,204,42,21);
            hud.setColor(0xffe7b5,Graphics.COLOR_TRANSPARENT);
            hud.drawText(104,22,Graphics.FONT_XTINY,topText,Graphics.TEXT_JUSTIFY_CENTER|Graphics.TEXT_JUSTIFY_VCENTER);
            hud.setColor(0xe0b976,Graphics.COLOR_TRANSPARENT);
            hud.drawText(104,66,Graphics.FONT_XTINY,"Full board",Graphics.TEXT_JUSTIFY_CENTER|Graphics.TEXT_JUSTIFY_VCENTER);
            zoomHudTop = topText;
        }
        dc.setClip(129,23,208,44);
        dc.drawBitmap(129,23,zoomHud as BufferedBitmap);
        dc.setClip(129,399,208,44);
        dc.drawBitmap(129,355,zoomHud as BufferedBitmap);
        dc.clearClip();
    }
}
