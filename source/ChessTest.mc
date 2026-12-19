import Toybox.Lang;
import Toybox.Test;

function chessFen(s as String) as Chess {
    var g = new Chess();
    var ch = s.toCharArray();
    var i = 0;
    var sq = 0;
    while (sq < 64) {
        var c = ch[i];
        i++;
        if (c == '/') {
            continue;
        }
        var n = c.toNumber() - '0'.toNumber();
        if (n >= 1 && n <= 8) {
            for (var k = 0; k < n; k++) {
                g.board[sq] = 0;
                sq++;
            }
            continue;
        }
        var w = "PNBRQK".find(c.toString());
        g.board[sq] = w != null ? w + 1 : -("pnbrqk".find(c.toString()) as Number) - 1;
        sq++;
    }
    g.turn = ch[i + 1] == 'w' ? 1 : -1;
    i += 3;
    g.castle = 0;
    while (ch[i] != ' ') {
        var bit = "KQkq".find(ch[i].toString());
        if (bit != null) {
            g.castle |= 1 << bit;
        }
        i++;
    }
    i++;
    g.ep = ch[i] == '-' ? -1 : (8 - (ch[i + 1].toNumber() - '0'.toNumber())) * 8 + ch[i].toNumber() - 'a'.toNumber();
    g.half = 0;
    g.hist = [g.key()];
    return g;
}

function moveCount(g as Chess) as Number {
    var count = 0;
    for (var i = 0; i < 64; i++) {
        var moves = g.moves(i);
        for (var j = 0; j < moves.size(); j++) {
            var to = moves[j];
            count += (g.board[i].abs() == 1 && (to < 8 || to > 55)) ? 4 : 1;
        }
    }
    return count;
}

function chessPlay(g as Chess, line as Array<Number>) as Void {
    for (var i = 0; i < line.size(); i += 2) {
        Test.assertMessage(g.play(line[i], line[i + 1], null), "illegal " + line[i] + "-" + line[i + 1]);
    }
}

(:test)
function chessPerftStartAndKiwipete(logger as Test.Logger) as Boolean {
    Test.assertEqual(moveCount(new Chess()), 20);
    Test.assertEqual(moveCount(chessFen("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1")), 48);
    return true;
}

(:test)
function chessPerftEndgame(logger as Test.Logger) as Boolean {
    var g = chessFen("8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1");
    Test.assertEqual(moveCount(g), 14);
    return true;
}

(:test)
function chessPerftRookEnding(logger as Test.Logger) as Boolean {
    var h = chessFen("4k3/8/8/8/8/8/8/4K2R w K - 0 1");
    Test.assertEqual(moveCount(h), 15);
    return true;
}

(:test)
function chessPerftPromotions(logger as Test.Logger) as Boolean {
    Test.assertEqual(moveCount(chessFen("r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1")), 6);
    Test.assertEqual(moveCount(chessFen("r2q1rk1/pP1p2pp/Q4n2/bbp1p3/Np6/1B3NBn/pPPP1PPP/R3K2R b KQ - 0 1")), 6);
    Test.assertEqual(moveCount(chessFen("rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8")), 44);
    return true;
}

(:test)
function chessPerftMiddlegame(logger as Test.Logger) as Boolean {
    Test.assertEqual(moveCount(chessFen("r4rk1/1pp1qppp/p1np1n2/2b1p1B1/2B1P1b1/P1NP1N2/1PP1QPPP/R4RK1 w - - 0 10")), 46);
    Test.assertEqual(moveCount(chessFen("rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1")), 20);
    return true;
}

(:test)
function chessFoolsMate(logger as Test.Logger) as Boolean {
    var g = new Chess();
    chessPlay(g, [53, 45, 12, 28, 54, 38]);
    Test.assertEqual(g.status(), "");
    chessPlay(g, [3, 39]);
    Test.assertEqual(g.status(), "Checkmate");
    Test.assertEqual(g.turn, 1);
    return true;
}

(:test)
function chessCheckAndStalemate(logger as Test.Logger) as Boolean {
    Test.assertEqual(chessFen("4r1k1/8/8/8/8/8/8/R3K2R w KQ - 0 1").status(), "Check");
    Test.assertEqual(chessFen("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1").status(), "Stalemate");
    return true;
}

(:test)
function chessEnPassant(logger as Test.Logger) as Boolean {
    var g = new Chess();
    chessPlay(g, [52, 36, 8, 16, 36, 28, 11, 27]);
    Test.assert(g.moves(28).indexOf(19) >= 0);
    chessPlay(g, [28, 19]);
    Test.assertEqual(g.board[27], 0);
    Test.assertEqual(g.board[19], 1);
    var late = new Chess();
    chessPlay(late, [52, 36, 8, 16, 36, 28, 11, 27, 48, 40, 16, 24]);
    Test.assertEqual(late.moves(28).indexOf(19), -1);
    return true;
}

(:test)
function chessCastlingMovesRook(logger as Test.Logger) as Boolean {
    var g = chessFen("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1");
    chessPlay(g, [60, 62]);
    Test.assertEqual(g.board[61], 4);
    Test.assertEqual(g.board[63], 0);
    chessPlay(g, [4, 2]);
    Test.assertEqual(g.board[3], -4);
    Test.assertEqual(g.board[0], 0);
    return true;
}

(:test)
function chessCastlingNeedsSafeSquares(logger as Test.Logger) as Boolean {
    var through = chessFen("r3k2r/8/8/8/8/8/5r2/R3K2R w KQkq - 0 1").moves(60);
    Test.assertEqual(through.indexOf(62), -1);
    Test.assert(through.indexOf(58) >= 0);
    var inCheck = chessFen("4r1k1/8/8/8/8/8/8/R3K2R w KQ - 0 1").moves(60);
    Test.assertEqual(inCheck.indexOf(62), -1);
    Test.assertEqual(inCheck.indexOf(58), -1);
    return true;
}

(:test)
function chessCastlingRightsLost(logger as Test.Logger) as Boolean {
    var g = chessFen("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1");
    chessPlay(g, [63, 55, 0, 8, 55, 63, 8, 0]);
    Test.assertEqual(g.moves(60).indexOf(62), -1);
    Test.assert(g.moves(60).indexOf(58) >= 0);
    chessPlay(g, [60, 61]);
    Test.assertEqual(g.moves(4).indexOf(2), -1);
    Test.assert(g.moves(4).indexOf(6) >= 0);
    return true;
}

(:test)
function chessPinAndIllegal(logger as Test.Logger) as Boolean {
    var g = chessFen("4k3/4r3/8/8/8/8/4B3/4K3 w - - 0 1");
    Test.assertEqual(g.moves(52).size(), 0);
    Test.assertEqual(g.play(52, 43, null), false);
    Test.assertEqual(g.moves(12).size(), 0);
    var s = new Chess();
    Test.assertEqual(s.play(52, 28, null), false);
    Test.assertEqual(s.play(12, 28, null), false);
    Test.assertEqual(s.turn, 1);
    Test.assertEqual(s.board[52], 1);
    return true;
}

(:test)
function chessPromotion(logger as Test.Logger) as Boolean {
    var g = chessFen("8/P6k/8/8/8/8/8/K7 w - - 0 1");
    Test.assert(g.play(8, 0, 2));
    Test.assertEqual(g.board[0], 2);
    var q = chessFen("8/P6k/8/8/8/8/8/K7 w - - 0 1");
    Test.assert(q.play(8, 0, null));
    Test.assertEqual(q.board[0], 5);
    var b = chessFen("k7/8/8/8/8/8/p6K/8 b - - 0 1");
    Test.assert(b.play(48, 56, 4));
    Test.assertEqual(b.board[56], -4);
    return true;
}

(:test)
function chessDraws(logger as Test.Logger) as Boolean {
    Test.assertEqual(chessFen("8/8/4k3/8/8/3NK3/8/8 w - - 0 1").status(), "Draw");
    Test.assertEqual(chessFen("8/8/4k3/8/8/4K3/8/2B1b3 w - - 0 1").status(), "Draw");
    Test.assertEqual(chessFen("8/8/4k3/8/8/4K3/8/2B2b2 w - - 0 1").status(), "");
    Test.assertEqual(chessFen("8/8/4k3/8/8/4K3/8/R7 w - - 0 1").status(), "");

    return true;
}

(:test)
function chessDrawByRule(logger as Test.Logger) as Boolean {
    var fifty = chessFen("8/8/4k3/8/8/4K3/8/R7 w - - 0 1");
    fifty.half = 98;
    chessPlay(fifty, [56, 57]);
    Test.assertEqual(fifty.status(), "");
    chessPlay(fifty, [20, 21]);
    Test.assertEqual(fifty.status(), "Draw");

    var rep = new Chess();
    chessPlay(rep, [62, 45, 6, 21, 45, 62, 21, 6, 62, 45, 6, 21, 45, 62]);
    Test.assertEqual(rep.status(), "");
    chessPlay(rep, [21, 6]);
    Test.assertEqual(rep.status(), "Draw");
    return true;
}


(:test)
function chessRepetitionRights(logger as Test.Logger) as Boolean {
    var g = new Chess();
    chessPlay(g, [52, 36]);
    var first = g.key();
    g.ep = -1;
    Test.assert(first.equals(g.key()));
    var legal = chessFen("4k3/8/8/8/3pP3/8/8/4K3 b - e3 0 1");
    var before = legal.key();
    legal.ep = -1;
    Test.assert(!before.equals(legal.key()));
    return true;
}
