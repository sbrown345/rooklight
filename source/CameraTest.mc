import Toybox.Test;
import Toybox.Lang;

function checkTaps(frames as Array<Number>) as Boolean {
    var view = new RooklightView();
    for (var k=0; k<frames.size(); k++) {
        var frame = frames[k];
        view.corners = CORNERS[frame] as Array<Number>;
        var centers = CENTERS[frame];
        for (var sq=0; sq<64; sq++) {
            Test.assertEqual(view.squareAt(centers[sq], centers[64+sq]), sq);
        }
        Test.assertEqual(view.squareAt(233, 30), -1);
    }
    return true;
}

(:test)
function orbitTaps(logger as Test.Logger) as Boolean {
    return checkTaps([0, 16]);
}

(:test)
function fixedTaps(logger as Test.Logger) as Boolean {
    return checkTaps([8, 17, 18]);
}
