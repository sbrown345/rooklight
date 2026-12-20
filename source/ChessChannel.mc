import Toybox.Ant;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;

enum LinkPhase { SEARCHING, CONFIRMING, LINKED, CLOSED }

class ChessChannel extends Ant.GenericChannel {
    const OFFER = 64;
    const JOIN = 65;
    const READY = 66;

    var phase as LinkPhase = SEARCHING;
    var side as Number;
    var table as Number;
    var ply as Number = 0;
    var packet as Array<Number>;
    hidden var view as RooklightView?;
    hidden var timer as Timer.Timer = new Timer.Timer();
    hidden var lastHeard as Number;

    function initialize(owner as RooklightView, color as Number, number as Number) {
        view = owner;
        side = color;
        table = number;
        lastHeard = System.getTimer();
        var id = (Math.rand() ^ lastHeard) & 0xffff;
        // Table, host ID (2), guest ID, ply (2), source or handshake, destination + promotion.
        packet = [0xa0+table, id>>8, id&255, 0, 0, 0, OFFER, 0];
        if (side<0) {
            packet[3] = 1 + id%255;
            packet[6] = JOIN;
        }
        var role = side>0 ? Ant.CHANNEL_TYPE_TX_NOT_RX : Ant.CHANNEL_TYPE_RX_NOT_TX;
        GenericChannel.initialize(method(:onMessage),new Ant.ChannelAssignment(role,Ant.NETWORK_PUBLIC));
    }

    function connect() as Boolean {
        var config = new Ant.DeviceConfig({
            :deviceNumber=>table, :deviceType=>82, :transmissionType=>1,
            :messagePeriod=>8192, :radioFrequency=>66,
            :searchTimeoutLowPriority=>12, :searchTimeoutHighPriority=>0
        });
        if (!GenericChannel.setDeviceConfig(config) || !GenericChannel.open()) {
            stop();
            return false;
        }
        timer.start(method(:checkTimeout),1000,true);
        if (side>0) { send(); }
        return true;
    }

    function stop() as Void {
        if (phase==CLOSED) { return; }
        phase = CLOSED;
        view = null;
        timer.stop();
        GenericChannel.release();
    }

    function checkTimeout() as Void {
        if (System.getTimer()-lastHeard >= (phase==SEARCHING ? 30000 : 6000)) {
            disconnect();
        } else if (side>0) {
            send();
        }
    }

    hidden function disconnect() as Void {
        var owner = view;
        stop();
        if (owner!=null) { owner.disconnected(); }
    }

    hidden function send() as Void {
        var msg = new Ant.Message();
        msg.setPayload(packet);
        if (side>0) { GenericChannel.sendBroadcast(msg); }
        else { GenericChannel.sendAcknowledge(msg); }
    }

    function moved(from as Number, to as Number, promotion as Number) as Void {
        ply++;
        packet[4] = ply>>8;
        packet[5] = ply&255;
        packet[6] = from;
        packet[7] = to | ((promotion-2)<<6);
        if (side>0) { send(); }
    }

    function onMessage(msg as Ant.Message) as Void {
        if (phase==CLOSED) { return; }
        var p = msg.getPayload();
        if (msg.messageId==Ant.MSG_ID_CHANNEL_RESPONSE_EVENT) {
            if (p.size()>=2 && p[0]==Ant.MSG_ID_RF_EVENT &&
                (p[1]==Ant.MSG_CODE_EVENT_RX_SEARCH_TIMEOUT || p[1]==Ant.MSG_CODE_EVENT_CHANNEL_CLOSED ||
                 p[1]==Ant.MSG_CODE_EVENT_RX_FAIL_GO_TO_SEARCH)) {
                disconnect();
            }
        } else if (msg.messageId==(side>0 ? Ant.MSG_ID_ACKNOWLEDGED_DATA : Ant.MSG_ID_BROADCAST_DATA)) {
            receive(p);
        }
    }

    function receive(p as Array<Number>) as Void {
        var owner = view;
        if (owner==null || p.size()!=8 || p[0]!=packet[0]) { return; }
        var seq = (p[4]<<8) | p[5];
        var from = p[6];
        if (phase==SEARCHING) {
            if (seq!=0) { return; }
            if (side>0) {
                if (from!=JOIN || p[1]!=packet[1] || p[2]!=packet[2] || p[3]==0) { return; }
                packet[3] = p[3];
                packet[6] = READY;
            } else {
                if (from!=OFFER || p[3]!=0) { return; }
                packet[1] = p[1];
                packet[2] = p[2];
            }
            phase = CONFIRMING;
            lastHeard = System.getTimer();
            send();
            return;
        }
        if (p[1]!=packet[1] || p[2]!=packet[2]) { return; }
        if (phase==CONFIRMING && side<0 && from==OFFER && p[3]==0) {
            send();
            return;
        }
        if (p[3]!=packet[3]) { return; }
        if (phase==CONFIRMING) {
            if (from!=READY || seq!=0) { return; }
            packet[6] = READY;
            phase = LINKED;
            owner.start(false);
        } else if (seq==ply+1 && from<64) {
            owner.remoteMove(from,p[7]&63,2+(p[7]>>6));
        } else if (seq!=ply && seq!=ply-1) {
            return;
        }
        lastHeard = System.getTimer();
        if (side<0) { send(); }
    }
}
