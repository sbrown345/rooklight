const cli = process.env.MJ;
const rows = (await Bun.file("source/Poses.mc").text()).split("const ROWS = ")[1]!;
const poses = JSON.parse(rows.split(";")[0]!) as number[][];
const opening = ["e2e4", "d7d5", "e4d5", "d8d5", "b1c3"];
function square(s:string) {
    return (8-Number(s[1]))*8+s.charCodeAt(0)-97;
}
function tap(frame:number, sq:number) {
    const r = 2*Math.floor(sq/8);
    const row = poses[frame]!;
    const x = 233+(row[r]!+row[r+2]!)*(2*(sq%8)-7)/16;
    const y = (row[r+1]!+row[r+3]!)/2;
    return `tap ${Math.round(x)} ${Math.round(y)}`;
}
for (const name of ["high","classic","low","tilt","castle"]) {
    const line = name==="castle" ? ["e2e4","e7e5","g1f3","b8c6","f1c4","g8f6","e1g1"] : opening;
    const script = ["wait 3500ms"];
    let pose = 8;
    function angle(next:number) {
        if (pose!==next) {
            script.push(next===0 ? "press up" : next===16 ? "press down" : "press enter","wait 1200ms");
            pose=next;
        }
        script.push("expect view.pose == "+pose);
    }
    angle(name==="high" ? 0 : name==="low" ? 16 : 8);
    for (const [i,move] of line.entries()) {
        const from=square(move), to=square(move.slice(2));
        script.push(tap(pose,from),"wait 450ms","expect view.selected == "+from);
        if (name==="tilt") angle([16,0,8,16,0][i]!);
        if (i===2 && name!=="castle") script.push("shot out/visuals/"+name+"-capture.png");
        script.push(tap(pose,to),"wait 1500ms","expect view.lastTo == "+to, "expect view.step == 16", "expect view.pose == "+pose);
    }
    if (name==="castle") script.push("expect view.rookFrom == 63","expect view.rookTo == 61");
    script.push("wait 500ms","shot out/visuals/"+name+"-final.png","perf");
    const result=Bun.spawnSync([...(cli?["bun",cli]:["mj"]),"record","bin/release/Rooklight.prg","out/visuals/"+name+".png",script.join("; ")]);
    console.log(name,result.stdout.toString().split("\n")[0],result.stderr.toString());
    await Bun.write("out/"+name+".log",result.stdout);
    if (result.exitCode) process.exit(1);
}
