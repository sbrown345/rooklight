import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class RooklightApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var view = new RooklightView();
        var saved = Application.Storage.getValue(SLOT);
        if (saved instanceof Array && saved.size()==2) {
            view.restore(saved[0] as Array<Application.Storage.ValueType>);
            view.undo = saved[1] as Array<Application.Storage.ValueType>?;
        }
        return [view, new RooklightDelegate(view)];
    }
}
