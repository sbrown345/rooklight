import Toybox.Attention;
import Toybox.Lang;
import Toybox.System;

function tone(hz as Number, ms as Number) as Attention.ToneProfile {
    return new Attention.ToneProfile(hz,ms);
}

// A piece landing: a soft knock, a firmer one for a capture, and a double one for check.
function knock(capture as Boolean, state as String) as Void {
    var check = state.equals("Check") || state.equals("Checkmate");
    var settings = System.getDeviceSettings();
    if (settings.tonesOn) {
        var notes = check ? [tone(740,30),tone(494,40),tone(740,30),tone(494,60)] :
            capture ? [tone(587,20),tone(392,30),tone(262,45)] :
            [tone(440,15),tone(294,25)];
        Attention.playTone({:toneProfile=>notes});
    }
    if (settings.vibrateOn) {
        var strength = check || capture ? 70 : 35;
        var pulse = new Attention.VibeProfile(strength,check || capture ? 60 : 35);
        Attention.vibrate(check ? [pulse,new Attention.VibeProfile(0,60),pulse] : [pulse]);
    }
}
