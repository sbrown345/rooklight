import Toybox.Lang;
import Toybox.Test;

function botThink(g as Chess, seed as Number) as Bot {
    var bot = new Bot(g, seed);
    var calls = 1;
    while (!bot.advance()) {
        calls++;
    }
    Test.assertMessage(calls <= 40, "took " + calls + " calls");
    return bot;
}

(:test)
function botTakesFreeQueen(logger as Test.Logger) as Boolean {
    var bot = botThink(chessFen("4k3/8/8/3q4/8/4N3/8/4K3 w - - 0 1"), 1);
    Test.assertEqual(bot.from, 44);
    Test.assertEqual(bot.to, 27);
    return true;
}

(:test)
function botPrefersMateToMaterial(logger as Test.Logger) as Boolean {
    var g = chessFen("6k1/5ppp/8/8/8/8/8/Rn4K1 w - - 0 1");
    var bot = botThink(g, 2);
    Test.assertEqual(bot.from, 56);
    Test.assertEqual(bot.to, 0);
    Test.assert(g.play(bot.from, bot.to, 5));
    Test.assertEqual(g.status(), "Checkmate");
    return true;
}

(:test)
function botDeclinesPoisonedPawn(logger as Test.Logger) as Boolean {
    var bot = botThink(chessFen("r3k3/8/8/2p5/1p6/8/8/1Q2K3 w - - 0 1"), 7);
    Test.assert(!(bot.from == 57 && bot.to == 33));
    return true;
}

(:test)
function botReportsNoMove(logger as Test.Logger) as Boolean {
    var bot = botThink(chessFen("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1"), 3);
    Test.assertEqual(bot.from, -1);
    Test.assertEqual(bot.to, -1);
    return true;
}
