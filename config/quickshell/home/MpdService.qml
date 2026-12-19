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
    property bool prefetchNextTrack: true
    property string musicDirectory: {
        const loc = String(StandardPaths.writableLocation(StandardPaths.MusicLocation) || "");
        if (loc.startsWith("file://")) return loc.slice(7);
        return loc !== "" ? loc : "";
    }
    property string peakCacheDirectory: {
        const loc = String(StandardPaths.writableLocation(StandardPaths.CacheLocation) || "");
        const base = loc.startsWith("file://") ? loc.slice(7) : loc;
        if (base !== "") return `${base.replace(/\/+$/, "")}/mpd-peaks`;
        const home = String(StandardPaths.writableLocation(StandardPaths.HomeLocation) || "");
        const h = home.startsWith("file://") ? home.slice(7) : home;
        return h !== "" ? `${h.replace(/\/+$/, "")}/.cache/quickshell/mpd-peaks` : "/tmp/quickshell_mpd_peaks";
    }

    property string _mpdState: "stop"
    property bool _hasSong: false
    property real _elapsed: 0
    property real _duration: 0
    property string _title: ""
    property string _artist: ""
    property string _album: ""
    property string _file: ""
    property string _prefetchFile: ""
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

    function _resolveTrackPath(relFile: string): string {
        const cleanFile = (relFile || "").replace(/^\/+/, "");
        const baseDir = root.musicDirectory.replace(/\/+$/, "");
        if (!cleanFile || !baseDir) return "";
        return `${baseDir}/${cleanFile}`;
    }

    function _peakExtractorScript(): string {
        return (
            'cache_dir="$1"; track="$2"; bars="$3"; ' +
            'mkdir -p "$cache_dir" 2>/dev/null || exit 0; ' +
            'sig=$(stat -c "%s:%Y" "$track" 2>/dev/null || echo "0"); ' +
            'key=$(printf "%s:%s:%s" "$track" "$sig" "$bars" | sha1sum | cut -c1-16); ' +
            'cache="${cache_dir}/peaks_${key}.txt"; ' +
            'if [ -s "$cache" ]; then cat "$cache"; exit 0; fi; ' +
            'exec python3 - "$track" "$bars" "$cache" <<\'PY\'\n' +
            'import array, math, os, subprocess, sys\n' +
            'track, bars, cache = sys.argv[1], int(sys.argv[2]), sys.argv[3]\n' +
            'try:\n' +
            '    p = subprocess.run([\n' +
            '        "ffmpeg", "-v", "error", "-nostdin", "-vn", "-sn", "-dn",\n' +
            '        "-i", track, "-map", "0:a:0", "-ac", "1", "-ar", "1000", "-f", "s16le", "-"\n' +
            '    ], capture_output=True, check=True)\n' +
            'except Exception:\n' +
            '    sys.exit(0)\n' +
            'buf = p.stdout\n' +
            'n = len(buf) // 2\n' +
            'if n <= 0:\n' +
            '    sys.exit(0)\n' +
            'samples = array.array("h")\n' +
            'samples.frombytes(buf[:n * 2])\n' +
            'if sys.byteorder != "little":\n' +
            '    samples.byteswap()\n' +
            'scale = 1.0 / 32768.0\n' +
            'raw = []\n' +
            'for b in range(bars):\n' +
            '    s = (b * n) // bars\n' +
            '    e = ((b + 1) * n) // bars\n' +
            '    if e <= s: e = min(n, s + 1)\n' +
            '    peak = 0\n' +
            '    sq_sum = 0.0\n' +
            '    for i in range(s, e):\n' +
            '        v = samples[i]\n' +
            '        av = -v if v < 0 else v\n' +
            '        if av > peak: peak = av\n' +
            '        sq_sum += v * v\n' +
            '    p_norm = peak * scale\n' +
            '    rms_norm = math.sqrt(sq_sum / (e - s)) * scale\n' +
            '    raw.append(0.65 * rms_norm + 0.35 * p_norm)\n' +
            'hi = max(raw) if raw else 0.0\n' +
            'if hi <= 0.0:\n' +
            '    sys.exit(0)\n' +
            'inv = 1.0 / hi\n' +
            'out = ",".join(f"{((x * inv) ** 0.82):.4f}" for x in raw)\n' +
            'tmp = f"{cache}.part.{os.getpid()}"\n' +
            'try:\n' +
            '    with open(tmp, "w", encoding="utf-8") as f:\n' +
            '        f.write(out)\n' +
            '    os.replace(tmp, cache)\n' +
            'except OSError:\n' +
            '    pass\n' +
            'print(out)\n' +
            'PY\n'
        );
    }

    function _extractCoverArt(relFile: string, artist: string, album: string): void {
        const cleanFile = (relFile || "").replace(/^\/+/, "");
        if (!cleanFile) return;

        const key = _cacheKeyForTrack(artist, album, cleanFile);
        const outPath = `/tmp/quickshell_mpd_art_${key}.jpg`;
        const fullTrackPath = _resolveTrackPath(cleanFile);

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
            '    mv -f "$tmp" "$out"; printf "file://%s\\n" "$out"; exit 0; ' +
            '  fi; ' +
            'fi; ' +
            'if command -v mpc >/dev/null 2>&1; then ' +
            '  if mpc readpicture "$rel" > "$tmp" 2>/dev/null && [ -s "$tmp" ]; then ' +
            '    mv -f "$tmp" "$out"; printf "file://%s\\n" "$out"; exit 0; ' +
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
        const fullTrackPath = _resolveTrackPath(relFile);

        root._peaks = [];
        peakProc.running = false;

        if (!fullTrackPath) {
            return;
        }

        peakProc.command = [
            "sh", "-c",
            _peakExtractorScript(),
            "sh", root.peakCacheDirectory, fullTrackPath, String(barCount)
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

    function _scheduleNextTrackPrefetch(currentFile: string): void {
        if (!root.prefetchNextTrack || !root._connected || !currentFile) return;
        if (prefetchQueueProc.running) return;
        prefetchQueueProc.running = true;
    }

    Process {
        id: prefetchQueueProc
        environment: root._mpcEnv
        command: [
            "sh", "-c",
            'cur=$(mpc -f "%file%" current 2>/dev/null); ' +
            '[ -n "$cur" ] || exit 0; ' +
            'pos=$(mpc -f "%position%\t%file%" playlist 2>/dev/null | awk -F"\\t" -v c="$cur" \'$2 == c {print $1; exit}\'); ' +
            '[ -n "$pos" ] || exit 0; ' +
            'next_file=$(mpc -f "%position%\t%file%" playlist 2>/dev/null | awk -F"\\t" -v p="$((pos + 1))" \'$1 == p {print $2; exit}\'); ' +
            '[ -n "$next_file" ] && printf "%s\\n" "$next_file"'
        ]
        stdout: StdioCollector {
            id: prefetchQueueCollector
            onStreamFinished: {
                const nextRel = (prefetchQueueCollector.text || "").trim();
                if (!nextRel || nextRel === root._file) return;

                const nextPath = root._resolveTrackPath(nextRel);
                if (!nextPath) return;
                if (prefetchProc.running && root._prefetchFile === nextRel) return;

                root._prefetchFile = nextRel;
                prefetchProc.running = false;
                prefetchProc.command = [
                    "sh", "-c",
                    'if command -v ionice >/dev/null 2>&1; then ' +
                    '  exec ionice -c 3 nice -n 19 sh -c "$1" _ "$2" "$3" "$4"; ' +
                    'else ' +
                    '  exec nice -n 19 sh -c "$1" _ "$2" "$3" "$4"; ' +
                    'fi',
                    "sh",
                    root._peakExtractorScript(),
                    root.peakCacheDirectory,
                    nextPath,
                    String(root.waveformBars)
                ];
                prefetchProc.running = true;
            }
        }
    }

    Process {
        id: prefetchProc
        environment: root._mpcEnv
        onExited: _ => {
            root._prefetchFile = "";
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
                if (fileChanged && nextFile !== "") {
                    root._scheduleNextTrackPrefetch(nextFile);
                }
            }
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root._connected = false;
                root._mpdState = "stop";
                root._hasSong = false;
                root._file = "";
                root._prefetchFile = "";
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
