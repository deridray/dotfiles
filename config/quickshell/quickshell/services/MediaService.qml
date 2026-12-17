pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root
    readonly property var players: Mpris.players.values
    property string selectedName: ""
    property string lastPlaying: ""
    property string pendingName: ""
    property bool pendingPlaying: false
    readonly property bool isPlaying: player && player.dbusName === pendingName
        && settle.running ? pendingPlaying : !!player?.isPlaying

    // Keep a manually controlled session even when a browser starts playing.
    readonly property var player: players.find(p => p.dbusName === selectedName)
        ?? players.find(p => p.isPlaying)
        ?? players.find(p => p.dbusName === lastPlaying)
        ?? players[0] ?? null
    readonly property var barPlayer: players.find(p => p.dbusName === selectedName)
        ?? players.find(p => p.isPlaying)
        ?? players.find(p => p.dbusName === lastPlaying)
        ?? players[0] ?? null

    onPlayersChanged: {
        if (!players.some(p => p.dbusName === selectedName)) selectedName = "";
    }
    onPlayerChanged: if (player?.isPlaying) lastPlaying = player.dbusName
    Connections {
        target: root.player
        function onIsPlayingChanged() {
            if (!root.player) return;
            if (root.player.isPlaying) root.lastPlaying = root.player.dbusName;
            if (root.player.dbusName === root.pendingName
                && root.player.isPlaying === root.pendingPlaying)
                settle.stop();
        }
    }

    function cycle(delta: int, surface: string): void {
        const count = players.length;
        if (count < 2) return;
        selectedName = players[(players.indexOf(player) + delta + count) % count].dbusName;
    }

    function toggle(surface: string): void {
        const current = player;
        if (!current?.canTogglePlaying) return;
        selectedName = current.dbusName;
        pendingName = current.dbusName;
        pendingPlaying = !isPlaying;
        settle.restart();
        const backend = current.dbusName.startsWith("org.mpris.MediaPlayer2.")
            ? current.dbusName.slice("org.mpris.MediaPlayer2.".length)
            : current.identity;
        Quickshell.execDetached(["playerctl", "-p", backend, "play-pause"]);
    }

    Timer {
        id: settle
        interval: 1800
        onTriggered: root.pendingName = ""
    }

    function skip(delta: int, surface: string): void {
        const current = player;
        if (!current || !(delta > 0 ? current.canGoNext : current.canGoPrevious)) return;
        selectedName = current.dbusName;
        if (delta > 0) current.next();
        else current.previous();
    }
}
