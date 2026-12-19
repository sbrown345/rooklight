import Toybox.Lang;
import Toybox.WatchUi;

class RooklightDelegate extends WatchUi.BehaviorDelegate {
    var view as RooklightView;

    function initialize(v as RooklightView) {
        BehaviorDelegate.initialize();
        view = v;
    }

    function onKey(e as KeyEvent) as Boolean {
        if (e.getKey()!=WatchUi.KEY_ENTER) { return false; }
        view.camera(8,!view.orbit);
        return true;
    }

    function onNextPage() as Boolean {
        view.camera(18,false);
        return true;
    }

    function onPreviousPage() as Boolean {
        view.camera(17,false);
        return true;
    }

    function onBack() as Boolean {
        if (view.skipFinale()) { return true; }
        if (view.selected < 0) { return false; }
        view.clearSelection();
        return true;
    }

    function onTap(e as ClickEvent) as Boolean {
        return touch(e.getCoordinates());
    }

    function onRelease(e as ClickEvent) as Boolean {
        return touch(e.getCoordinates());
    }

    function touch(p as Array<Number>) as Boolean {
        view.tap(p[0], p[1]);
        return true;
    }
}
