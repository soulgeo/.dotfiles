import QtQuick
import Qt.labs.platform
import Quickshell.Io

Item {
    id: root
    visible: false

    property string host: "127.0.0.1"
    property int port: 6600
    property string preferredPlayerName: "MPD"
    property int waveformBars: 256
    property string musicDirectory: {
        const loc = String(StandardPaths.writableLocation(StandardPaths.MusicLocation) || "");
        if (loc.startsWith("file://")) return loc.slice(7);
        return loc !== "" ? loc : "";
    }

    property string _mpdState: "stop"
    property bool _hasSong: false
    property real _elapsed: 0
    property real _duration: 0
    property string _title: ""
    property string _artist: ""
    property string _album: ""
    property string _file: ""
    property string _artUrl: ""
    property var _peaks: []
    property bool _connected: false

    readonly property var activePlayer: root._connected ? root : null
    readonly property bool hasPlayer: root._connected
    readonly property int playerCount: root._connected ? 1 : 0
    readonly property bool isPlaying: root._connected && root._mpdState === "play"
    readonly property string playerIdentity: "MPD"
    readonly property string trackTitle: root._connected ? root._title : ""
    readonly property string trackArtist: root._connected ? root._artist : ""
    readonly property string trackAlbum: root._connected ? root._album : ""
    readonly property string trackArtUrl: root._connected ? root._artUrl : ""
    readonly property var trackPeaks: root._connected ? root._peaks : []

    readonly property bool canControl: root._connected
    readonly property bool canTogglePlaying: root._connected
    readonly property bool canGoNext: root._connected
    readonly property bool canGoPrevious: root._connected
    readonly property bool canSeek: root._connected && root._duration > 0

    readonly property bool lengthSupported: root._connected && root._duration > 0
    readonly property real length: root._connected ? Math.max(0, root._duration) : 0
    readonly property bool positionSupported: root._connected && root._duration > 0
    readonly property real position: root._connected ? Math.max(0, root._elapsed) : 0

    readonly property var _mpcEnv: ({ "MPD_HOST": root.host, "MPD_PORT": String(root.port) })

    function _parseTimeToSec(t: string): real {
        if (!t) return 0;
        const parts = t.split(":");
        if (parts.length === 2) return (parseInt(parts[0], 10) || 0) * 60 + (parseFloat(parts[1]) || 0);
        if (parts.length === 3) return (parseInt(parts[0], 10) || 0) * 3600 + (parseInt(parts[1], 10) || 0) * 60 + (parseFloat(parts[2]) || 0);
        return parseFloat(t) || 0;
    }

    function _basename(path: string): string {
        if (!path) return "";
        const idx = path.lastIndexOf("/");
        return idx >= 0 ? path.slice(idx + 1) : path;
    }

    function _slug(str: string): string {
        return (str || "").toLowerCase().replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "");
    }

    function _cacheKeyForTrack(artist: string, album: string, relFile: string): string {
        const a = _slug(artist);
        const al = _slug(album);
        if (a || al) {
            return `${a}_${al}`.slice(0, 80);
        }
        const slashIdx = relFile.lastIndexOf("/");
        const dirPart = slashIdx >= 0 ? relFile.slice(0, slashIdx) : relFile;
        return (_slug(dirPart) || "track").slice(0, 80);
    }

    function _extractCoverArt(relFile: string, artist: string, album: string): void {
        const cleanFile = (relFile || "").replace(/^\/+/, "");
        if (!cleanFile) return;

        const key = _cacheKeyForTrack(artist, album, cleanFile);
        const outPath = `/tmp/quickshell_mpd_art_${key}.jpg`;
        const baseDir = root.musicDirectory.replace(/\/+$/, "");
        const fullTrackPath = baseDir ? `${baseDir}/${cleanFile}` : "";

        if (artProc.running) {
            artProc.running = false;
        }

        artProc.command = [
            "sh", "-c",
            'out="$1"; track="$2"; rel="$3"; ' +
            'if [ -s "$out" ]; then printf "file://%s\\n" "$out"; exit 0; fi; ' +
            'tmp="${out}.part.$$"; rm -f "$tmp"; ' +
            'if [ -n "$track" ] && [ -f "$track" ] && command -v ffmpeg >/dev/null 2>&1; then ' +
            '  if ffmpeg -loglevel error -y -i "$track" -an -vcodec copy "$tmp" 2>/dev/null && [ -s "$tmp" ]; then ' +
            '    mv -f "$tmp" "$out"; printf "file://\%s\\n" "$out"; exit 0; ' +
            '  fi; ' +
            'fi; ' +
            'if command -v mpc >/dev/null 2>&1; then ' +
            '  if mpc readpicture "$rel" > "$tmp" 2>/dev/null && [ -s "$tmp" ]; then ' +
            '    mv -f "$tmp" "$out"; printf "file://\%s\\n" "$out"; exit 0; ' +
            '  fi; ' +
            'fi; ' +
            'rm -f "$tmp"',
            "sh", outPath, fullTrackPath, cleanFile
        ];
        artProc.running = true;
    }

    Process {
        id: artProc
        environment: root._mpcEnv
        stdout: StdioCollector {
            id: artCollector
            onStreamFinished: {
                const found = (artCollector.text || "").trim();
                if (found !== "" && root._artUrl !== found) {
                    root._artUrl = found;
                }
            }
        }
    }

    function _extractWaveformPeaks(relFile: string, bars: int): void {
        const barCount = (bars && bars > 0) ? bars : 256;
        const cleanFile = (relFile || "").replace(/^\/+/, "");
        const baseDir = root.musicDirectory.replace(/\/+$/, "");
        const fullTrackPath = baseDir ? `${baseDir}/${cleanFile}` : "";

        root._peaks = [];
        peakProc.running = false;

        if (!cleanFile || !fullTrackPath) {
            return;
        }

        peakProc.command = [
            "python3", "-c",
            "import hashlib, math, os, struct, subprocess, sys\n" +
            "track, bars = sys.argv[1], int(sys.argv[2])\n" +
            "try:\n" +
            "    st = os.stat(track)\n" +
            "    sig = f'{track}:{st.st_size}:{st.st_mtime_ns}:{bars}'.encode()\n" +
            "except OSError:\n" +
            "    sig = f'{track}:{bars}'.encode()\n" +
            "cache = f'/tmp/quickshell_mpd_peaks_{hashlib.sha1(sig).hexdigest()[:16]}.txt'\n" +
            "if os.path.isfile(cache) and os.path.getsize(cache) > 0:\n" +
            "    with open(cache, 'r', encoding='utf-8') as f:\n" +
            "        print(f.read().strip())\n" +
            "    sys.exit(0)\n" +
            "try:\n" +
            "    p = subprocess.run(['ffmpeg', '-v', 'error', '-i', track, '-ac', '1', '-ar', '4000', '-f', 's16le', '-'], capture_output=True, check=True)\n" +
            "except Exception:\n" +
            "    sys.exit(0)\n" +
            "data = p.stdout\n" +
            "n = len(data) // 2\n" +
            "if n <= 0:\n" +
            "    sys.exit(0)\n" +
            "vals = [v[0] / 32768.0 for v in struct.iter_unpack('<h', data[:n*2])]\n" +
            "raw = []\n" +
            "for b in range(bars):\n" +
            "    s = (b * n) // bars\n" +
            "    e = ((b + 1) * n) // bars\n" +
            "    if e <= s: e = min(n, s + 1)\n" +
            "    chunk = vals[s:e]\n" +
            "    peak = max((abs(x) for x in chunk), default=0.0)\n" +
            "    rms = math.sqrt(sum(x * x for x in chunk) / len(chunk)) if chunk else 0.0\n" +
            "    raw.append(0.65 * rms + 0.35 * peak)\n" +
            "hi = max(raw) if raw else 0.0\n" +
            "if hi <= 0.0:\n" +
            "    sys.exit(0)\n" +
            "norm = [((x / hi) ** 0.82) for x in raw]\n" +
            "out = ','.join(f'{x:.4f}' for x in norm)\n" +
            "tmp = cache + f'.part.{os.getpid()}'\n" +
            "try:\n" +
            "    with open(tmp, 'w', encoding='utf-8') as f:\n" +
            "        f.write(out)\n" +
            "    os.replace(tmp, cache)\n" +
            "except OSError:\n" +
            "    pass\n" +
            "print(out)\n",
            fullTrackPath, String(barCount)
        ];
        peakProc.running = true;
    }

    Process {
        id: peakProc
        environment: root._mpcEnv
        stdout: StdioCollector {
            id: peakCollector
            onStreamFinished: {
                const raw = (peakCollector.text || "").trim();
                if (!raw) {
                    root._peaks = [];
                    return;
                }
                const parts = raw.split(",");
                const arr = [];
                for (let i = 0; i < parts.length; i++) {
                    const num = parseFloat(parts[i]);
                    arr.push(isNaN(num) ? 0 : Math.max(0, Math.min(1, num)));
                }
                root._peaks = arr;
            }
        }
    }

    Timer {
        id: refreshDebounce
        interval: 50
        repeat: false
        onTriggered: {
            if (!statusProc.running) {
                statusProc.running = true;
            }
        }
    }

    function refreshState(): void {
        refreshDebounce.restart();
    }

    Process {
        id: statusProc
        running: true
        environment: root._mpcEnv
        command: ["mpc", "-f", "%artist%\t%album%\t%title%\t%file%", "status"]

        stdout: StdioCollector {
            id: statusCollector
            onStreamFinished: {
                const lines = (statusCollector.text || "").split("\n");
                let sawStateLine = false;
                let nextArtist = root._artist;
                let nextAlbum = root._album;
                let nextTitle = root._title;
                let nextFile = root._file;
                let nextState = root._mpdState;
                let nextHasSong = root._hasSong;
                let nextDuration = root._duration;
                let nextElapsed = root._elapsed;

                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i];
                    if (!line.trim()) continue;

                    if (line.indexOf("\t") !== -1) {
                        const cols = line.split("\t");
                        const artist = (cols[0] || "").trim();
                        const album = (cols[1] || "").trim();
                        const title = (cols[2] || "").trim();
                        const file = (cols[3] || "").trim();
                        nextArtist = artist;
                        nextAlbum = album;
                        nextTitle = title !== "" ? title : root._basename(file);
                        nextFile = file;
                    } else {
                        const trimmed = line.trim();
                        if (trimmed.startsWith("[playing]") || trimmed.startsWith("[paused]")) {
                            sawStateLine = true;
                            nextState = trimmed.startsWith("[playing]") ? "play" : "pause";
                            nextHasSong = true;

                            const timeMatch = trimmed.match(/(\d+:\d+(?::\d+)?)\/(\d+:\d+(?::\d+)?)/);
                            if (timeMatch) {
                                const parsedDur = root._parseTimeToSec(timeMatch[2]);
                                if (parsedDur > 0) nextDuration = parsedDur;
                                if (!seekGraceTimer.running) {
                                    nextElapsed = root._parseTimeToSec(timeMatch[1]);
                                }
                            }
                        }
                    }
                }

                root._connected = true;
                if (!sawStateLine && lines.some(l => l.trim().startsWith("volume:"))) {
                    nextState = "stop";
                    nextHasSong = false;
                }

                const fileChanged = nextFile !== root._file;
                root._artist = nextArtist;
                root._album = nextAlbum;
                root._title = nextTitle;
                root._file = nextFile;
                root._duration = nextDuration;
                if (!seekGraceTimer.running) {
                    root._elapsed = nextElapsed;
                }
                root._mpdState = nextState;
                root._hasSong = nextHasSong;

                if (fileChanged) {
                    root._artUrl = "";
                }
                if (fileChanged || (nextFile !== "" && root._artUrl === "")) {
                    root._extractCoverArt(nextFile, nextArtist, nextAlbum);
                }
                if (fileChanged || (nextFile !== "" && root._peaks.length === 0)) {
                    root._extractWaveformPeaks(nextFile, root.waveformBars);
                }
            }
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root._connected = false;
                root._mpdState = "stop";
                root._hasSong = false;
                root._file = "";
                root._artUrl = "";
                root._peaks = [];
            }
        }
    }

    Timer {
        id: seekGraceTimer
        interval: 400
        repeat: false
    }

    Process {
        id: actionProc
        environment: root._mpcEnv
        command: ["mpc", "toggle"]
        onExited: _ => root.refreshState()
    }

    function _runAction(args: var): void {
        actionProc.running = false;
        actionProc.command = ["mpc"].concat(args);
        actionProc.running = true;
    }

    Process {
        id: idleProc
        running: true
        environment: root._mpcEnv
        command: ["mpc", "idleloop", "player", "mixer", "options"]
        stdout: SplitParser {
            onRead: _ => root.refreshState()
        }
        onExited: _ => {
            root._connected = false;
            reconnectTimer.running = true;
        }
    }

    Timer {
        id: reconnectTimer
        interval: 3000
        repeat: false
        onTriggered: {
            idleProc.running = false;
            idleProc.running = true;
            root.refreshState();
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.isPlaying && !seekGraceTimer.running
        onTriggered: {
            root._elapsed = root._duration > 0
                ? Math.min(root._duration, root._elapsed + 1)
                : root._elapsed + 1;
        }
    }

    function togglePlaying(): void {
        if (!root._connected) return;
        root._mpdState = (root._mpdState === "play") ? "pause" : "play";
        _runAction(["toggle"]);
    }

    function next(): void {
        if (!root._connected) return;
        _runAction(["next"]);
    }

    function previous(): void {
        if (!root._connected) return;
        _runAction(["prev"]);
    }

    function seekTo(seconds: real): void {
        if (!root._connected || root._duration <= 0) return;
        const target = Math.max(0, Math.min(root._duration, seconds));
        root._elapsed = target;
        seekGraceTimer.restart();
        _runAction(["seek", String(Math.round(target))]);
    }

    function selectNextPlayer(): void {}
}
