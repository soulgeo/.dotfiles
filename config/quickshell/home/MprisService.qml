import QtQuick
import Quickshell.Services.Mpris

Item {
    id: root
    visible: false

    property string preferredPlayerName: ""

    readonly property var players: Mpris.players.values

    readonly property MprisPlayer activePlayer: {
        const list = root.players;
        if (!list || list.length === 0) return null;

        // Always prioritize an actively playing player
        for (let i = 0; i < list.length; i++) {
            const p = list[i];
            if (p && p.isPlaying) return p;
        }

        // Next, respect manual selection if still present
        if (root.preferredPlayerName !== "") {
            for (let i = 0; i < list.length; i++) {
                const p = list[i];
                if (p && p.dbusName === root.preferredPlayerName) return p;
            }
        }

        // Next, prefer a paused player or one with a track title
        for (let i = 0; i < list.length; i++) {
            const p = list[i];
            if (p && (p.playbackState === MprisPlaybackState.Paused || p.trackTitle !== "")) {
                return p;
            }
        }

        return list[0] || null;
    }

    readonly property bool hasPlayer: activePlayer !== null
    readonly property int playerCount: players ? players.length : 0
    readonly property bool isPlaying: activePlayer ? activePlayer.isPlaying : false
    readonly property string playerIdentity: activePlayer ? (activePlayer.identity || "Player") : ""
    readonly property string trackTitle: activePlayer ? (activePlayer.trackTitle || "") : ""
    readonly property string trackArtist: activePlayer ? (activePlayer.trackArtist || "") : ""
    readonly property string trackAlbum: activePlayer ? (activePlayer.trackAlbum || "") : ""
    readonly property string trackArtUrl: activePlayer ? (activePlayer.trackArtUrl || "") : ""

    readonly property bool canControl: activePlayer ? activePlayer.canControl : false
    readonly property bool canTogglePlaying: activePlayer
        ? (activePlayer.canTogglePlaying || activePlayer.canPlay || activePlayer.canPause)
        : false
    readonly property bool canGoNext: activePlayer ? activePlayer.canGoNext : false
    readonly property bool canGoPrevious: activePlayer ? activePlayer.canGoPrevious : false
    readonly property bool canSeek: activePlayer ? activePlayer.canSeek : false

    readonly property bool lengthSupported: activePlayer ? activePlayer.lengthSupported : false
    readonly property real length: (activePlayer && activePlayer.length > 0) ? activePlayer.length : 0
    readonly property bool positionSupported: activePlayer ? activePlayer.positionSupported : false
    readonly property real position: (activePlayer && activePlayer.position >= 0) ? activePlayer.position : 0

    function togglePlaying(): void {
        if (!activePlayer || !canTogglePlaying) return;
        if (activePlayer.canTogglePlaying) {
            activePlayer.togglePlaying();
        } else if (activePlayer.isPlaying && activePlayer.canPause) {
            activePlayer.pause();
        } else if (!activePlayer.isPlaying && activePlayer.canPlay) {
            activePlayer.play();
        }
    }

    function next(): void {
        if (activePlayer && activePlayer.canGoNext) {
            activePlayer.next();
        }
    }

    function previous(): void {
        if (activePlayer && activePlayer.canGoPrevious) {
            activePlayer.previous();
        }
    }

    function seekTo(seconds: real): void {
        if (!activePlayer || !activePlayer.canSeek) return;
        const maxLen = length > 0 ? length : seconds;
        activePlayer.position = Math.max(0, Math.min(maxLen, seconds));
    }

    function selectNextPlayer(): void {
        const list = root.players;
        if (!list || list.length <= 1) return;
        const currentIdx = list.indexOf(activePlayer);
        const nextIdx = (currentIdx + 1) % list.length;
        const nextPlayer = list[nextIdx];
        if (nextPlayer) {
            root.preferredPlayerName = nextPlayer.dbusName;
        }
    }
}
