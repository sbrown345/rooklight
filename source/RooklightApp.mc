import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class RooklightApp extends Application.AppBase {
    var current as RooklightView?;

    function onStop(state as Dictionary?) as Void {
        var view = current;
        if (view!=null) { view.stopRadio(); }
    }

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var view = new RooklightView();
        current = view;
        view.loadSaved();
        return [view, new RooklightDelegate(view)];
    }
}
