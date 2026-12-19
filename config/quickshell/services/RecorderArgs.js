// Plain argument arrays only. GSR parses the source and track separators.
function number(value, fallback, min, max, label) {
    const n = value == null || value === "" ? fallback : Number(value);
    if (!Number.isInteger(n) || n < min || n > max)
        throw Error(label + " must be between " + min + " and " + max);
    return n;
}

function audioTracks(o) {
    const mode = o.audio ?? 0;
    const selected = [];
    const names = (o.apps || []).filter(Boolean);
    const devices = mode === 6 ? (o.devices || []).filter(Boolean) : [];
    const split = !!o.split;
    if (mode === 1) return [];
    if (mode === 0 || mode === 3) selected.push("default_output");
    if (mode === 2 || mode === 3) selected.push("default_input");
    if (mode === 4 || mode === 5) {
        if (!names.length) throw Error("Select at least one app in Recorder → Audio");
        if (names.some(n => /[|\r\n]/.test(n))) throw Error("Invalid application name");
        const apps = names.map(n => (mode === 5 ? "app-inverse:" : "app:") + n);
        // Exclusions must share one track to avoid adding excluded audio back.
        if (mode === 5) selected.push(apps.join("|"));
        else selected.push(...apps);
    }
    if (mode >= 4) {
        if (o.addMic) selected.push("default_input");
        if (devices.some(n => /[|\r\n]/.test(n))) throw Error("Invalid audio device");
        selected.push(...devices.map(n => "device:" + n));
    }
    if (!selected.length) throw Error("Choose an audio device or select silent");
    return split ? selected : [selected.join("|")];
}

function build(o, job) {
    const args = ["gpu-screen-recorder"];
    const src = o.source || "screen";
    const audioOnly = src === "audio only";
    const replay = job.mode === "replay";
    const stream = job.mode === "stream";
    const shot = job.mode === "screenshot";
    const codec = job.codec;
    const format = job.format;
    if (audioOnly && job.mode !== "record") throw Error("Audio only supports regular recording");
    if (!shot) args.push("-ipc",job.socket);
    if (!audioOnly) {
        let target = src;
        if (src === "custom") {
            if (!o.customSource) throw Error("Enter a GSR capture source");
            target = o.customSource;
        }
        if (o.camera && !shot) {
            const camera = o.cameraSource || "/dev/video0;width=25%;height=25%;halign=end;valign=end";
            if (!/^\/dev\/video\d+(;[^|]*)?$/.test(camera)) throw Error("Select a valid camera device");
            target += "|" + camera;
        }
        args.push("-w", target, "-cursor", o.cursor === false ? "no" : "yes");
        if (src === "region") {
            const box = job.box || o.region;
            if (!/^\d+x\d+\+-?\d+\+-?\d+$/.test(box)) throw Error("Use a region such as 800x600+100+50");
            args.push("-region", box);
        }
        if (src === "portal") {
            if (o.restorePortal) args.push("-restore-portal-session", "yes");
            if (o.portalToken) args.push("-portal-session-token-filepath", o.portalToken);
        }
        if (o.resolution) {
            if (!/^\d+x\d+$/.test(o.resolution)) throw Error("Use a size such as 1920x1080");
            args.push("-s",o.resolution);
        }
    }
    if (shot) return args.concat(["-o", job.file]);
    const tracks = audioTracks(o);
    if (audioOnly && !tracks.length) throw Error("Choose an audio source first");
    if ((audioOnly || stream || format === "flv") && tracks.length > 1)
        throw Error("Select mixed audio for this output format");
    for (const track of tracks) args.push("-a",track);
    if (tracks.length) {
        const ac = ["","opus","aac","mp3"][o.audioCodec];
        if (!audioOnly && ac) args.push("-ac",ac);
        if (o.audioBitrate) args.push("-ab",String(number(o.audioBitrate,0,0,1024,"Audio bitrate")));
    }
    if (!audioOnly) {
        if (o.cpu && !["auto","h264"].includes(codec)) throw Error("CPU encoding requires H.264");
        if (src === "portal" && codec.includes("hdr")) throw Error("Portal capture does not support HDR");
        if (o.frameMode === 2 && src !== "portal") throw Error("Content frame rate requires portal on Wayland");
        if (format === "webm" && (!["vp8","vp9","av1"].includes(codec) || (tracks.length && o.audioCodec > 1)))
            throw Error("WebM needs VP8, VP9 or AV1 and Opus audio");
        args.push("-f",String(number(o.fps,job.fps,1,1000,"FPS")), "-c",format);
        if (codec !== "auto") args.push("-k",codec);
        if (o.cpu) args.push("-encoder","cpu");
        else if (o.fallback) args.push("-fallback-cpu-encoding","yes");
        if (o.frameMode) args.push("-fm",o.frameMode === 1 ? "cfr" : "content");
        const bm = ["","qp","vbr","cbr"][o.bitrateMode] || ((stream || replay) ? "cbr" : "auto");
        const rate = number(o.bitrate,stream ? 8000 : [10000,20000,40000,60000][o.quality] || 40000,1,1000000,"Video bitrate");
        args.push("-bm",bm,"-q",bm === "cbr" ? String(rate) : job.quality);
        if (o.keyint) {
            if (!(Number(o.keyint) > 0 && isFinite(Number(o.keyint)))) throw Error("Enter a positive keyframe interval");
            args.push("-keyint",o.keyint);
        }
        if (o.fullRange) args.push("-cr","full");
        if (o.yuv444) args.push("-pixfmt","yuv444");
        if (o.tune) args.push("-tune","quality");
        if (o.lowPower) args.push("-low-power","yes");
        if (replay) {
            args.push("-r",String(job.seconds),"-replay-storage",o.disk ? "disk" : "ram");
            if (o.restart) args.push("-restart-replay-on-save","yes");
            if (o.dateFolders) args.push("-df","yes");
        }
        if (replay || stream) args.push("-ro",job.recordDir);
    }
    if (o.noMetadata) args.push("-exclude-metadata","yes");
    if (o.timestamp && !stream) args.push("-write-first-frame-ts","yes");
    if (o.glDebug) args.push("-gl-debug","yes");
    if (o.quiet) args.push("-v","no");
    for (const [key,flag] of [["postSave","-sc"],["muxOptions","-ffmpeg-opts"],["videoOptions","-ffmpeg-video-opts"],["audioOptions","-ffmpeg-audio-opts"]])
        if (o[key]) args.push(flag,o[key]);
    if (o.plugins) for (const path of o.plugins.split(";")) if (path.trim()) args.push("-p",path.trim());
    return args.concat(["-o", stream ? job.url : replay ? job.replayDir : job.file]);
}
