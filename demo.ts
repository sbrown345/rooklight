const cli = process.env.MJ;
const src = (await Bun.file("source/Poses.mc").text()).split("const CENTERS = ")[1]!;
const centers = JSON.parse(src.split(";")[0]!) as number[][];
const finaleSource = await Bun.file("source/FinaleFrames.mc").text();
const checkpoints = [["SWEEP_END", "sweep"], ["IMPACT", "impact"], ["CURTAIN", ""]].map(([key, shot]) => {
    const found = finaleSource.match(new RegExp("^\\s*const "+key+" = (\\d+);", "m"));
    if (!found) throw new Error("source/FinaleFrames.mc has no const "+key);
    return { shot, frame: Number(found[1]) };
});
const opening = ["e2e4", "d7d5", "e4d5", "d8d5", "b1c3"];
const lines: Record<string, string[]> = {
    promotion: ["a2a4","h7h5","a4a5","h5h4","a5a6","h4h3","a6b7","h3g2","b7a8"],
    queen: ["e2e4","e7e5","d1h5","b8c6","h5e5","c6e5"],
    high: opening, classic: opening, low: opening,
    orbit: ["a2a4","e7e5","g1f3","d7d5","f3e5","h7h5","b1c3","h5h4"],
    castle: ["e2e4","e7e5","g1f3","b8c6","f1c4","g8f6","e1g1"],
    scholar: ["e2e4","e7e5","f1c4","b8c6","d1h5","g8f6","h5f7"],
    fool: ["f2f3","e7e5","g2g4","d8h4"],
};
const mates = new Set(["scholar", "fool"]);
const picked = process.argv.slice(2);
const unknown = picked.filter((n) => !Object.hasOwn(lines,n));
if (unknown.length) {
    console.error("unknown replay "+unknown.join(", ")+"; choose from "+Object.keys(lines).join(", "));
    process.exit(2);
}
const captureAt: Record<string, number> = { high: 2, classic: 2, low: 2, orbit: 4 };
function square(s:string) {
    return (8-Number(s[1]))*8+s.charCodeAt(0)-97;
}
function tap(frame:number, sq:number) {
    const c = centers[frame]!;
    return `tap ${Math.round(c[sq]!)} ${Math.round(c[64+sq]!)}`;
}
const KNIGHT = [[-2,-1],[-2,1],[-1,-2],[-1,2],[1,-2],[1,2],[2,-1],[2,1]];
const DIRS = [[-1,-1],[-1,1],[1,-1],[1,1],[-1,0],[1,0],[0,-1],[0,1]];
function initBoard() {
    return [
        -4,-2,-3,-5,-6,-3,-2,-4, -1,-1,-1,-1,-1,-1,-1,-1,
        0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,
        1,1,1,1,1,1,1,1, 4,2,3,5,6,3,2,4,
    ];
}
function pseudo(b:number[], f:number) {
    const p = b[f]!, s = p>0?1:-1, t = Math.abs(p), r = f>>3, c = f&7, out:number[] = [];
    if (t===1) {
        const n = f-8*s;
        if (b[n]===0) { out.push(n); if (r===(s>0?6:1) && b[n-8*s]===0) out.push(n-8*s); }
        for (const dc of [-1,1]) if (c+dc>=0 && c+dc<8 && b[n+dc]!*s<0) out.push(n+dc);
        return out;
    }
    if (t===2) {
        for (const [dr,dc] of KNIGHT) {
            const rr=r+dr!, cc=c+dc!;
            if (rr>=0&&rr<8&&cc>=0&&cc<8&&b[rr*8+cc]!*s<=0) out.push(rr*8+cc);
        }
        return out;
    }
    for (let i=t===4?4:0; i<(t===3?4:8); i++) {
        const [dr,dc] = DIRS[i]!;
        let rr=r, cc=c;
        for (let j=0; j<(t===6?1:7); j++) {
            rr+=dr!; cc+=dc!;
            if (rr<0||rr>7||cc<0||cc>7) break;
            const v = b[rr*8+cc]!*s;
            if (v<=0) out.push(rr*8+cc);
            if (v!==0) break;
        }
    }
    if (t===6 && f===60 && b[61]===0 && b[62]===0 && b[63]===4) out.push(62);
    return out;
}
function playBoard(b:number[], from:number, to:number) {
    const p = b[from]!;
    if (Math.abs(p)===6 && to-from===2) { b[from+1]=b[from+3]!; b[from+3]=0; }
    b[to] = Math.abs(p)===1 && (to<8||to>=56) ? (p>0?5:-5) : p;
    b[from] = 0;
}
function clampZoom(c:number[], bx:number, by:number) {
    const xs = [0,7,56,63].map(s=>c[s]!), ys = [0,7,56,63].map(s=>c[64+s]!);
    return [Math.max(Math.min(...xs), Math.min(Math.max(...xs), bx)), Math.max(Math.min(...ys), Math.min(Math.max(...ys), by))] as const;
}
for (const [name, line] of Object.entries(lines)) {
    if (picked.length && !picked.includes(name)) continue;
    const script = ["wait 900ms", "tap 233 384", "wait 400ms", "tap 233 131", "wait 1500ms", "expect view.page == 0", "expect view.solo == false", "expect view.pose == 8"];
    let pose = 8;
    let orbit = false;
    const board = initBoard();
    let turn = 1;
    function press(key:string, next:number) {
        script.push("press "+key, "wait 1200ms", "expect view.pose == "+next);
        pose = next;
    }
    if (name==="high") press("up", 17);
    if (name==="low") press("down", 18);
    if (name==="orbit") { press("enter", 8); script.push("wait 3s"); orbit = true; }
    for (const [i,move] of line.entries()) {
        if (name==="orbit" && i===line.length-1) { press("enter", 8); orbit = false; }
        const from=square(move), to=square(move.slice(2)), file=to%8;
        const c = centers[pose]!;
        const movs = Array.from({length:64},(_,s)=>s).filter(s=>board[s]!*turn>0 && pseudo(board,s).length>0);
        const fx = c[from]!, fy = c[64+from]!;
        const nearMov = movs.filter(m=>(fx-c[m]!)**2 + (fy-(c[64+m]!-8))**2 <= 3364);
        script.push(tap(pose,from));
        if (nearMov.length>=2) {
            script.push("wait 250ms","expect view.zoom > 1","tap 233 233");
        }
        script.push("wait 450ms","expect view.selected == "+from);
        if (i===captureAt[name]) script.push("shot out/visuals/"+name+"-capture.png");
        const leg = pseudo(board, from);
        const all = [from, ...leg];
        const minX = Math.min(...all.map(s=>c[s]!)), maxX = Math.max(...all.map(s=>c[s]!));
        const minY = Math.min(...all.map(s=>c[64+s]!)), maxY = Math.max(...all.map(s=>c[64+s]!));
        const fit = Math.min(2.5, maxX>minX ? 280/(maxX-minX) : 2.5, maxY>minY ? 230/(maxY-minY) : 2.5);
        if (fit>=1.65) {
            const [zx,zy] = clampZoom(c, Math.trunc((minX+maxX)/2), Math.trunc((minY+maxY)/2));
            const sx = 233 + Math.round((c[to]!-zx)*fit);
            const sy = 233 + Math.round((c[64+to]!-zy)*fit);
            script.push(`tap ${sx} ${sy}`);
        } else {
            script.push(tap(pose,to));
            const tx = c[to]!, ty = c[64+to]!;
            const nearLeg = leg.filter(s=>(tx-c[s]!)**2 + (ty-(c[64+s]!-(board[s]!==0?8:0)))**2 <= 3364);
            const adjLeg = leg.some(s=>s!==to && (tx-c[s]!)**2 + (ty-c[64+s]!)**2 <= 3136);
            if (nearLeg.length>1 || adjLeg) {
                script.push("wait 250ms","expect view.zoom > 1","tap 233 233");
            }
        }
        playBoard(board, from, to);
        turn = -turn;
        if (name==="promotion" && i===line.length-1) {
            script.push("wait 600ms", "expect view.pending == 0", "shot out/visuals/picker.png", "tap 107 233");
        }
        script.push("until view.step == 8 3s","expect view.step == 8");
        const departure = pose;
        if (orbit) {
            const aim = file<3 ? 0 : file>4 ? 16 : pose;
            pose += Math.max(-8, Math.min(8, aim-pose));
        }
        script.push("expect view.pose == "+(departure+pose)/2, "until view.step == 16 4s", "wait 320ms",
            "expect view.lastTo == "+to, "expect view.step == 16", "expect view.pose == "+pose);
    }
    if (name==="promotion") script.push("expect view.game.board[0] == 5");
    if (name==="castle") script.push("expect view.rookFrom == 63","expect view.rookTo == 61");
    if (mates.has(name)) {
        script.push('expect view.state == "Checkmate"');
        for (const { shot, frame } of checkpoints) {
            script.push("until view.finale.frame == "+frame+" 6s", "expect view.finale.frame == "+frame);
            if (shot) script.push("frames 1", "shot out/visuals/"+name+"-"+shot+".png");
        }
        script.push("wait 800ms", "shot out/visuals/"+name+"-result.png",
            "tap 233 414", "wait 500ms", 'expect view.state == ""', "expect view.lastFrom == -1",
            "expect view.lastTo == -1", 'expect view.caption == "Tap a piece"');
    }
    script.push("wait 500ms","shot out/visuals/"+name+"-final.png","perf");
    const result=Bun.spawnSync([...(cli?["bun",cli]:["mj"]),"record","bin/release/Rooklight.prg","out/visuals/"+name+".png",script.join("; ")]);
    console.log(name,result.stdout.toString().split("\n")[0],result.stderr.toString());
    await Bun.write("out/"+name+".log",result.stdout);
    if (result.exitCode) process.exit(1);
}
