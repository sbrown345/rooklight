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

(:test)
function zoomPickAndMove(logger as Test.Logger) as Boolean {
    var view = new RooklightView();
    view.start(false);
    // Tap near e2 in crowded start opens ZOOM_PICK
    view.tap(view.centers[52], view.centers[64+52]);
    Test.assertEqual(view.selected, -1);
    Test.assert(view.zoom > 2.0);
    // Tap e2 in zoomed view selects it and frames e3/e4
    view.tap(view.toScreenX(view.centers[52]), view.toScreenY(view.centers[64+52]));
    Test.assertEqual(view.selected, 52);
    Test.assert(view.zoom > 2.0);
    // Tap Full board zooms out while keeping selection
    view.tap(233, 420);
    Test.assertEqual(view.zoom, 1.0);
    Test.assertEqual(view.selected, 52);
    // Tap e4 on full board zooms in because e3 is adjacent
    view.tap(view.centers[36], view.centers[64+36]);
    Test.assert(view.zoom > 2.0);
    Test.assertEqual(view.selected, 52);
    // Tap e4 in zoomed view plays the move and resets zoom
    view.tap(view.toScreenX(view.centers[36]), view.toScreenY(view.centers[64+36]));
    Test.assertEqual(view.lastTo, 36);
    Test.assertEqual(view.zoom, 1.0);
    Test.assertEqual(view.selected, -1);
    return true;
}

(:test)
function zoomBackAndButtons(logger as Test.Logger) as Boolean {
    var view = new RooklightView();
    view.start(false);
    // Enter ZOOM_PICK and back out without pausing
    view.tap(view.centers[52], view.centers[64+52]);
    Test.assert(view.zoom > 2.0);
    Test.assert(view.back());
    Test.assertEqual(view.zoom, 1.0);
    Test.assertEqual(view.page, BOARD);
    // Enter ZOOM_PICK, step cursor with buttons, confirm to select, step and confirm to move
    view.tap(view.centers[52], view.centers[64+52]);
    view.stepCursor(1);
    Test.assert(view.cursor >= 0);
    var picked = view.cursor;
    view.confirmCursor();
    Test.assertEqual(view.selected, picked);
    view.stepCursor(1);
    Test.assertEqual(view.cursor, 0);
    var dest = view.legal[0];
    view.confirmCursor();
    Test.assertEqual(view.lastTo, dest);
    Test.assertEqual(view.zoom, 1.0);
    return true;
}
