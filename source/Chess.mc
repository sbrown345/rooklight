import Toybox.Lang;

const CHESS_KNIGHT = [-2, -1, -2, 1, -1, -2, -1, 2, 1, -2, 1, 2, 2, -1, 2, 1];
const CHESS_DIRS = [-1, -1, -1, 1, 1, -1, 1, 1, -1, 0, 1, 0, 0, -1, 0, 1];

class Chess {
    public var board as Array<Number>;
    public var turn as Number = 1;
    public var castle as Number = 15;
    public var ep as Number = -1;
    public var half as Number = 0;
    public var hist as Array<String> = [];

    function initialize() {
        board = [
            -4, -2, -3, -5, -6, -3, -2, -4,
            -1, -1, -1, -1, -1, -1, -1, -1,
            0, 0, 0, 0, 0, 0, 0, 0,
            0, 0, 0, 0, 0, 0, 0, 0,
            0, 0, 0, 0, 0, 0, 0, 0,
            0, 0, 0, 0, 0, 0, 0, 0,
            1, 1, 1, 1, 1, 1, 1, 1,
            4, 2, 3, 5, 6, 3, 2, 4
        ];
        hist = [key()];
    }

    function moves(from as Number) as Array<Number> {
        var out = [] as Array<Number>;
        if (from < 0 || from > 63 || board[from] * turn <= 0) {
            return out;
        }
        var cand = pseudo(from);
        var k = king(turn);
        var p = board[from];
        board[from] = 0;
        var free = k != from && !attacked(k, -turn);
        board[from] = p;
        for (var i = 0; i < cand.size(); i++) {
            if ((free && cand[i] != ep) || safeAfter(from, cand[i])) {
                out.add(cand[i]);
            }
        }
        return out;
    }

    function play(from as Number, to as Number, promotion as Number?) as Boolean {
        if (moves(from).indexOf(to) < 0) {
            return false;
        }
        var p = board[from];
        var s = turn;
        var t = p * s;
        half = (t == 1 || board[to] != 0) ? 0 : half + 1;
        if (t == 1 && to == ep) {
            board[to + 8 * s] = 0;
        }
        if (t == 6 && to - from == 2) {
            board[from + 1] = board[from + 3];
            board[from + 3] = 0;
        } else if (t == 6 && from - to == 2) {
            board[from - 1] = board[from - 4];
            board[from - 4] = 0;
        }
        board[to] = p;
        board[from] = 0;
        if (t == 1 && (to < 8 || to > 55)) {
            board[to] = s * ((promotion != null && promotion >= 2 && promotion <= 5) ? promotion : 5);
        }
        castle &= ~(rightsAt(from) | rightsAt(to));
        ep = (t == 1 && (to - from == 16 || from - to == 16)) ? (from + to) / 2 : -1;
        turn = -s;
        if (half == 0) {
            hist = [] as Array<String>;
        }
        hist.add(key());
        return true;
    }

    function status() as String {
        var check = attacked(king(turn), -turn);
        var any = false;
        for (var i = 0; i < 64 && !any; i++) {
            any = board[i] * turn > 0 && moves(i).size() > 0;
        }
        if (!any) {
            return check ? "Checkmate" : "Stalemate";
        }
        if (half >= 100 || deadPosition() || repeats() >= 3) {
            return "Draw";
        }
        return check ? "Check" : "";
    }

    hidden function pseudo(f as Number) as Array<Number> {
        var p = board[f];
        var s = p > 0 ? 1 : -1;
        var t = p * s;
        var r = f / 8;
        var c = f % 8;
        var out = [] as Array<Number>;
        if (t == 1) {
            var n = f - 8 * s;
            if (board[n] == 0) {
                out.add(n);
                if (r == (s > 0 ? 6 : 1) && board[n - 8 * s] == 0) {
                    out.add(n - 8 * s);
                }
            }
            for (var dc = -1; dc <= 1; dc += 2) {
                if (c + dc >= 0 && c + dc < 8 && (board[n + dc] * s < 0 || n + dc == ep)) {
                    out.add(n + dc);
                }
            }
            return out;
        }
        if (t == 2) {
            for (var i = 0; i < 8; i++) {
                var rr = r + CHESS_KNIGHT[2 * i];
                var cc = c + CHESS_KNIGHT[2 * i + 1];
                if (rr >= 0 && rr < 8 && cc >= 0 && cc < 8 && board[rr * 8 + cc] * s <= 0) {
                    out.add(rr * 8 + cc);
                }
            }
            return out;
        }
        var i1 = t == 3 ? 4 : 8;
        for (var i = t == 4 ? 4 : 0; i < i1; i++) {
            var dr = CHESS_DIRS[2 * i];
            var dc = CHESS_DIRS[2 * i + 1];
            var d = dr * 8 + dc;
            var n = dr < 0 ? r : (dr > 0 ? 7 - r : 7);
            var m = dc < 0 ? c : (dc > 0 ? 7 - c : 7);
            if (m < n) {
                n = m;
            }
            if (t == 6 && n > 1) {
                n = 1;
            }
            var q = f;
            for (var j = 0; j < n; j++) {
                q += d;
                var v = board[q] * s;
                if (v <= 0) {
                    out.add(q);
                }
                if (v != 0) {
                    break;
                }
            }
        }
        if (t == 6) {
            var home = s > 0 ? 60 : 4;
            var k = s > 0 ? 1 : 4;
            if (f == home && !attacked(f, -s)) {
                if ((castle & k) != 0 && board[f + 1] == 0 && board[f + 2] == 0 && board[f + 3] == 4 * s
                        && !attacked(f + 1, -s) && !attacked(f + 2, -s)) {
                    out.add(f + 2);
                }
                if ((castle & (2 * k)) != 0 && board[f - 1] == 0 && board[f - 2] == 0 && board[f - 3] == 0
                        && board[f - 4] == 4 * s && !attacked(f - 1, -s) && !attacked(f - 2, -s)) {
                    out.add(f - 2);
                }
            }
        }
        return out;
    }

    hidden function safeAfter(f as Number, t as Number) as Boolean {
        var p = board[f];
        var cap = board[t];
        var epSq = (p * p == 1 && t == ep) ? t + 8 * p : -1;
        var epPawn = epSq >= 0 ? board[epSq] : 0;
        board[t] = p;
        board[f] = 0;
        if (epSq >= 0) {
            board[epSq] = 0;
        }
        var s = p > 0 ? 1 : -1;
        var ok = !attacked(king(s), -s);
        board[f] = p;
        board[t] = cap;
        if (epSq >= 0) {
            board[epSq] = epPawn;
        }
        return ok;
    }

    hidden function king(s as Number) as Number {
        return board.indexOf(6 * s);
    }

    hidden function attacked(sq as Number, by as Number) as Boolean {
        if (sq < 0) {
            return false;
        }
        var r = sq / 8;
        var c = sq % 8;
        var pr = r + by;
        if (pr >= 0 && pr < 8) {
            if ((c > 0 && board[pr * 8 + c - 1] == by) || (c < 7 && board[pr * 8 + c + 1] == by)) {
                return true;
            }
        }
        for (var i = 0; i < 8; i++) {
            var rr = r + CHESS_KNIGHT[2 * i];
            var cc = c + CHESS_KNIGHT[2 * i + 1];
            if (rr >= 0 && rr < 8 && cc >= 0 && cc < 8 && board[rr * 8 + cc] == 2 * by) {
                return true;
            }
        }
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
            var q = sq;
            for (var j = 1; j <= n; j++) {
                q += d;
                var v = board[q] * by;
                if (v != 0) {
                    if (v == 5 || v == line || (j == 1 && v == 6)) {
                        return true;
                    }
                    break;
                }
            }
        }
        return false;
    }

    hidden function rightsAt(sq as Number) as Number {
        if (sq == 60) { return 3; }
        if (sq == 63) { return 1; }
        if (sq == 56) { return 2; }
        if (sq == 4) { return 12; }
        if (sq == 7) { return 4; }
        if (sq == 0) { return 8; }
        return 0;
    }

    hidden function deadPosition() as Boolean {
        var minors = 0;
        var colours = 0;
        for (var i = 0; i < 64; i++) {
            var t = board[i] < 0 ? -board[i] : board[i];
            if (t == 1 || t == 4 || t == 5) {
                return false;
            }
            if (t == 2 || t == 3) {
                minors++;
                colours |= t == 2 ? 4 : 1 << ((i / 8 + i % 8) % 2);
            }
        }
        return minors <= 1 || colours == 1 || colours == 2;
    }

    function key() as String {
        var capture = -1;
        if (ep >= 0) {
            for (var d = -1; d <= 1; d += 2) {
                var pawn = ep + 8 * turn + d;
                if (ep % 8 + d >= 0 && ep % 8 + d < 8 && board[pawn] == turn && safeAfter(pawn, ep)) {
                    capture = ep;
                }
            }
        }
        var result = turn.toString() + "/" + castle + "/" + capture;
        for (var row = 0; row < 64; row += 8) {
            var packed = 0;
            for (var col = 0; col < 8; col++) {
                packed = (packed << 4) | (board[row + col] + 6);
            }
            result += "/" + packed;
        }
        return result;
    }

    hidden function repeats() as Number {
        var k = hist[hist.size() - 1];
        var n = 0;
        for (var i = 0; i < hist.size(); i++) {
            if (hist[i].equals(k)) {
                n++;
            }
        }
        return n;
    }
}
