import Toybox.Lang;

const BOT_VALUE = [0, 100, 300, 320, 500, 900, 2000];
const BOT_MATE = 100000;
const BOT_GEN_PIECES = 4;
const BOT_EVAL_UNITS = 3;
const BOT_CHECK_PIECES = 4;

class Bot {
    public var from as Number = -1;
    public var to as Number = -1;
    public var promotion as Number = 5;
    hidden var risks as Array<Number> = [];

    hidden var sim as Chess;
    hidden var side as Number;
    hidden var seed as Number;
    hidden var cands as Array<Number> = [];
    hidden var scan as Number = 0;
    hidden var next as Number = 0;
    hidden var best as Number = -2 * BOT_MATE;
    hidden var opening as Boolean;
    hidden var endgame as Boolean;
    hidden var ahead as Boolean;
    hidden var work as Number = 0;

    function initialize(game as Chess, seed as Number) {
        sim = new Chess();
        sim.board = game.board.slice(0, null);
        sim.turn = game.turn;
        sim.castle = game.castle;
        sim.ep = game.ep;
        side = game.turn;
        self.seed = seed;
        var home = 0;
        var own = 0;
        var theirs = 0;
        for (var i = 0; i < 64; i++) {
            var p = sim.board[i] * side;
            var v = BOT_VALUE[p < 0 ? -p : p];
            if (p > 0 && p < 6) {
                own += v;
            } else if (p < 0 && p > -6) {
                theirs += v;
            }
            if ((p == 2 || p == 3) && i / 8 == (side > 0 ? 7 : 0)) {
                home++;
            }
        }
        opening = home >= 2;
        endgame = own + theirs <= 2600;
        ahead = own - theirs >= 300;
    }

    function percent() as Number {
        if (scan<64) { return scan*25/64; }
        return cands.size()==0 ? 100 : 25+75*next/cands.size();
    }

    function advance() as Boolean {
        if (scan < 64) {
            var pieces = 0;
            while (scan < 64 && pieces < BOT_GEN_PIECES) {
                if (sim.board[scan] * side > 0) {
                    var kind = sim.board[scan]*side;
                    if (kind!=6 && cheapest(scan,-side,true)>0) { risks.add(scan); }
                    var m = sim.moves(scan);
                    for (var j = 0; j < m.size(); j++) {
                        var first = kind==1 && (m[j]<8 || m[j]>=56) ? 2 : 5;
                        for (var a=first; a<=5; a++) {
                            cands.add(a*4096 + scan*64 + m[j]);
                        }
                    }
                    pieces++;
                }
                scan++;
            }
            return false;
        }
        var units = 0;
        while (next < cands.size() && units < BOT_EVAL_UNITS) {
            var c = cands[next];
            next++;
            var f = c / 64 % 64;
            var t = c % 64;
            work = 0;
            var score = evaluate(f, t, c/4096);
            units += 1 + work / BOT_CHECK_PIECES;
            if (score > best) {
                best = score;
                from = f;
                to = t;
                promotion = c/4096;
                if (best>=BOT_MATE) { return true; }
            }
        }
        return next >= cands.size();
    }

    hidden function evaluate(f as Number, t as Number, promote as Number) as Number {
        var b = sim.board;
        var p = b[f];
        var s = side;
        var kind = p * s;
        var captured = b[t];
        var epSq = (kind == 1 && t == sim.ep) ? t + 8 * s : -1;
        var rookFrom = -1;
        var rookTo = -1;
        if (kind == 6 && t - f == 2) {
            rookFrom = f + 3;
            rookTo = f + 1;
        } else if (kind == 6 && f - t == 2) {
            rookFrom = f - 4;
            rookTo = f - 1;
        }
        var score = 0;
        if (epSq >= 0) {
            captured = b[epSq];
            b[epSq] = 0;
        }
        score += BOT_VALUE[captured < 0 ? -captured : captured];
        b[f] = 0;
        b[t] = p;
        if (kind == 1 && (t < 8 || t > 55)) {
            b[t] = promote * s;
            score += BOT_VALUE[promote]-100;
        }
        if (rookFrom >= 0) {
            b[rookTo] = b[rookFrom];
            b[rookFrom] = 0;
        }

        var mate = false;
        var reply = (kind == 1 && (t - f == 16 || f - t == 16)) ? (f + t) / 2 : -1;
        if (cheapest(b.indexOf(-6 * s), s, false) > 0) {
            mate = !canMove(-s, reply);
            score += mate ? BOT_MATE : 40;
        } else if (((ahead && endgame) || kind==1 && (t<8 || t>55)) && !canMove(-s, reply)) {
            score -= BOT_MATE / 4;
        }
        if (!mate) {
            score -= worstThreat(t);
            score += position(f, t, kind, rookFrom >= 0);
            score += random() % 24;
        }

        if (rookFrom >= 0) {
            b[rookFrom] = b[rookTo];
            b[rookTo] = 0;
        }
        b[f] = p;
        b[t] = epSq >= 0 ? 0 : captured;
        if (epSq >= 0) {
            b[epSq] = captured;
        }
        return score;
    }

    hidden function worstThreat(t as Number) as Number {
        var b = sim.board;
        var worst = 0;
        for (var j = -1; j < risks.size(); j++) {
            var sq = j<0 ? t : risks[j];
            var p = b[sq] * side;
            if (p <= 0 || p == 6 || BOT_VALUE[p] <= worst) {
                continue;
            }
            var attacker = cheapest(sq, -side, false);
            if (attacker == 0) {
                continue;
            }
            var loss = BOT_VALUE[p];
            if (cheapest(sq, side, false) > 0) {
                loss -= BOT_VALUE[attacker];
            }
            if (loss > worst) {
                worst = loss;
            }
        }
        return worst * 9 / 10;
    }

    hidden function position(f as Number, t as Number, kind as Number, castles as Boolean) as Number {
        var score = 0;
        var gain = centre(t) - centre(f);
        if (kind == 1) {
            var rank = side > 0 ? 7 - t / 8 : t / 8;
            var file = t % 8;
            if (opening && (file == 3 || file == 4)) {
                score += 30;
            }
            score += endgame ? rank * 12 : gain * 3;
        } else if (kind == 2 || kind == 3) {
            score += gain * (kind == 2 ? 9 : 5);
            if (opening && f / 8 == (side > 0 ? 7 : 0)) {
                score += 25;
            }
        } else if (kind == 5) {
            score += opening ? -25 : gain * 2;
        } else if (kind == 6) {
            if (castles) {
                score += 60;
            } else {
                score += endgame ? gain * 8 : -35;
            }
        } else if (kind == 4 && opening) {
            score -= 15;
        }
        return score;
    }

    hidden function centre(sq as Number) as Number {
        var r = 2 * (sq / 8) - 7;
        var c = 2 * (sq % 8) - 7;
        return 7 - ((r < 0 ? -r : r) + (c < 0 ? -c : c)) / 2;
    }

    hidden function canMove(s as Number, ep as Number) as Boolean {
        var keep = sim.turn;
        var keepEp = sim.ep;
        sim.turn = s;
        sim.ep = ep;
        var any = false;
        var k = sim.board.indexOf(6 * s);
        if (k >= 0) {
            any = sim.moves(k).size() > 0;
        }
        for (var i = 0; i < 64 && !any; i++) {
            if (i != k && sim.board[i] * s > 0) {
                any = sim.moves(i).size() > 0;
                work++;
            }
        }
        sim.turn = keep;
        sim.ep = keepEp;
        return any;
    }

    hidden function cheapest(sq as Number, by as Number, xray as Boolean) as Number {
        if (sq < 0) {
            return 0;
        }
        var b = sim.board;
        var r = sq / 8;
        var c = sq % 8;
        var pr = r + by;
        if (pr >= 0 && pr < 8 && ((c > 0 && b[pr * 8 + c - 1] == by) || (c < 7 && b[pr * 8 + c + 1] == by))) {
            return 1;
        }
        for (var i = 0; i < 8; i++) {
            var rr = r + CHESS_KNIGHT[2 * i];
            var cc = c + CHESS_KNIGHT[2 * i + 1];
            if (rr >= 0 && rr < 8 && cc >= 0 && cc < 8 && b[rr * 8 + cc] == 2 * by) {
                return 2;
            }
        }
        var low = 0;
        for (var i = 0; i < 8; i++) {
            var dr = CHESS_DIRS[2 * i];
            var dc = CHESS_DIRS[2 * i + 1];
            var d = dr * 8 + dc;
            var n = dr < 0 ? r : (dr > 0 ? 7 - r : 7);
            var m = dc < 0 ? c : (dc > 0 ? 7 - c : 7);
            if (m < n) {
                n = m;
            }
            var line = i < 4 ? 3 : 4;
            var through = xray;
            var q = sq;
            for (var j = 1; j <= n; j++) {
                q += d;
                var v = b[q] * by;
                if (v < 0 && through) {
                    through = false;
                    continue;
                }
                if (v != 0) {
                    if ((v == 5 || v == line || (j == 1 && v == 6)) && (low == 0 || v < low)) {
                        low = v;
                    }
                    break;
                }
            }
        }
        return low;
    }

    hidden function random() as Number {
        seed = (seed * 1103515245 + 12345) & 0x7fffffff;
        return seed >> 16;
    }
}
