const transforms = ["normal", "90", "180", "270", "flipped", "flipped-90", "flipped-180", "flipped-270"]

function read(data) {
    return data.filter(o => o.enabled).map(o => {
        const modes = o.modes.map(m => ({
            width: m.width, height: m.height, current: m.current, preferred: m.preferred,
            hz: +(m.refresh > 1000 ? m.refresh / 1000 : m.refresh).toFixed(3)
        }))
        const mode = modes.find(m => m.current)
        const rr = transforms.indexOf(String(o.transform))
        if (!mode || rr < 0 || !(o.scale > 0) || !/^[\w.-]+$/.test(o.name))
            throw Error("Unsupported output format for " + o.name)
        return size({name:o.name, model:o.model, modes, mode, rr, scale:o.scale,
            vrr:!!o.adaptive_sync, x:o.position.x, y:o.position.y})
    })
}

function size(o) {
    const m = o.mode
    return Object.assign({}, o, {
        w: Math.round((o.rr % 2 ? m.height : m.width) / o.scale),
        h: Math.round((o.rr % 2 ? m.width : m.height) / o.scale)
    })
}

function overlaps(a,b) {
    return a.x < b.x+b.w && b.x < a.x+a.w && a.y < b.y+b.h && b.y < a.y+a.h
}

// Choose the closest free edge, with a small magnet for aligned corners.
function dock(outputs, index, x, y) {
    const a = outputs[index], others = outputs.filter((_,i) => i !== index)
    let best = null, distance = Infinity
    function tryAt(px,py) {
        const c = Object.assign({}, a, {x:Math.round(px), y:Math.round(py)})
        const d = (c.x-x)**2 + (c.y-y)**2
        if (d < distance && !others.some(o => overlaps(c,o))) {
            best = c
            distance = d
        }
    }
    function align(v,start,end) {
        if (Math.abs(v-start)<80) return start
        if (Math.abs(v-end)<80) return end
        return v
    }
    for (const b of others) {
        const dx = b.x+b.w-a.w, dy = b.y+b.h-a.h
        for (const px of [b.x-a.w,b.x+b.w]) {
            for (const py of [align(y,b.y,dy),b.y,dy])
                if (py < b.y+b.h && py+a.h > b.y) tryAt(px,py)
        }
        for (const py of [b.y-a.h,b.y+b.h]) {
            for (const px of [align(x,b.x,dx),b.x,dx])
                if (px < b.x+b.w && px+a.w > b.x) tryAt(px,py)
        }
    }
    return normalize(outputs.map((o,i) => i === index && best ? best : o))
}

function normalize(outputs) {
    const x = Math.min(...outputs.map(o=>o.x)), y = Math.min(...outputs.map(o=>o.y))
    return outputs.map(o=>Object.assign({},o,{x:o.x-x,y:o.y-y}))
}

function edit(outputs,index,changes) {
    const old = outputs[index], next = size(Object.assign({},old,changes))
    const list = outputs.map((o,i) => i === index ? next : Object.assign({},o,{
        x:o.x >= old.x+old.w ? o.x+next.w-old.w : o.x,
        y:o.y >= old.y+old.h ? o.y+next.h-old.h : o.y
    }))
    return normalize(list)
}

function command(outputs, previous) {
    const args = ["wlr-randr"]
    for (const [i,o] of outputs.entries()) {
        const m = o.mode
        args.push("--output",o.name,"--mode",m.width+"x"+m.height+"@"+m.hz+"Hz",
            "--pos",o.x+","+o.y,"--scale",String(o.scale),"--transform",transforms[o.rr])
        if (o.vrr !== previous[i].vrr) args.push("--adaptive-sync",o.vrr ? "enabled" : "disabled")
    }
    return args
}

function fields(o) {
    return {width:o.mode.width,height:o.mode.height,refresh:o.mode.hz,x:o.x,y:o.y,
        scale:o.scale,rr:o.rr,vrr:Number(o.vrr)}
}

function rewrite(text, outputs, original) {
    const eol = text.includes("\r\n") ? "\r\n" : "\n"
    const lines = text.split(eol)
    outputs.forEach((o,i) => {
        const values = fields(o), before = fields(original[i])
        const changed = Object.keys(values).some(k => values[k] !== before[k])
        const exact = "^"+o.name.replace(/\./g,"\\.")+"$"
        let found = false
        for (let j=0;j<lines.length;j++) {
            const match = /^(\s*monitor_rule\s*=\s*)(.*?)(\s*(?:#.*)?)$/.exec(lines[j])
            if (!match) continue
            const parts = match[2].split(",")
            const keys = {}
            for (const part of parts) {
                const pos = part.indexOf(":")
                if (pos > 0) keys[part.slice(0,pos).trim()] = part.slice(pos+1).trim()
            }
            if (![exact,o.name,"^"+o.name+"$"].includes(keys.name)) continue
            if (!changed) return
            if (found || keys.make || keys.model || keys.serial)
                throw Error("Multiple or hardware-specific rules for "+o.name)
            found = true
            for (const key of Object.keys(values)) {
                if (key in keys) {
                    if (values[key] === before[key]) continue
                    for (let n=0;n<parts.length;n++) {
                        if (parts[n].split(":")[0].trim() === key)
                            parts[n] = parts[n].replace(/(:\s*)\S+/,(_,prefix)=>prefix+values[key])
                    }
                } else if (!["rr","vrr"].includes(key) || values[key] || before[key])
                    parts.push(key+":"+values[key])
            }
            lines[j] = match[1]+parts.join(",")+match[3]
        }
        if (!found) {
            const at = lines.findIndex(line=>/^\s*monitor_rule\s*=/.test(line))
            lines.splice(at < 0 ? (lines[lines.length-1]==="" ? lines.length-1 : lines.length) : at,0,
                "monitor_rule=name:"+exact+","+Object.keys(values).map(k=>k+":"+values[k]).join(","))
        }
    })
    return lines.join(eol)
}
