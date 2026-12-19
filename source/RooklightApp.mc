import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class RooklightApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var view = new RooklightView();
        return [view, new RooklightDelegate(view)];
    }
}
