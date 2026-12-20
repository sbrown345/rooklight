const cli = process.env.MJ;
const prg = "bin/release/Rooklight.prg";
const centers = JSON.parse((await Bun.file("source/Poses.mc").text()).split("const CENTERS = ")[1]!.split(";")[0]!)[8] as number[];

function tap(square: number) {
    return "tap "+centers[square]+" "+centers[square+64];
}

function play(name: string, steps: string[], record = false) {
    const cmd = record ? ["record",prg,"out/visuals/"+name+".png"] : ["run",prg];
    const result = Bun.spawnSync([...(cli ? ["bun",cli] : ["mj"]), ...cmd, [...steps,"perf"].join("; ")]);
    const log = result.stdout.toString()+result.stderr.toString();
    console.log(name,log.split("\n").filter(line=>/worst frame|warning|failed|Error|recorded/.test(line)).join("\n"));
    if (result.exitCode) throw new Error(log);
    return Bun.write("out/"+name+".log",log);
}

function position(fen: string, rights=0) {
    const board = Array.from(fen).flatMap(c=>{
        if (c==="/") return [];
        if (/\d/.test(c)) return Array(Number(c)).fill(0);
        return [("PNBRQK".indexOf(c.toUpperCase())+1)*(c===c.toUpperCase()?1:-1)];
    });
    if (board.length!==64) throw new Error(fen);
    return "storage set match-1 "+JSON.stringify([[board,-1,rights,-1,0,[],-1,-1,"Tap a piece","",true],null]);
}

const reply = ["until view.game.turn == 1 12s","expect view.game.turn == 1","until view.step == 16 4s","expect view.step == 16"];
const opening = ["wait 1s","tap 233 318","wait 1500ms","expect view.solo == true",tap(52),"wait 250ms","tap 233 233","wait 350ms","tap 233 158"];
await play("solo",[
    ...opening,...reply,"wait 450ms","shot out/visuals/solo-reply.png",
    tap(62),"wait 250ms","tap 233 233","wait 350ms","tap 188 158",...reply,"wait 500ms",
    "press back","wait 700ms","expect view.page == 2","shot out/visuals/solo-pause.png",
    "tap 233 318","wait 700ms","expect view.game.board[62] == 2","expect view.game.board[36] == 1",
    "expect view.game.turn == 1","expect view.page == 0"
],true);
await play("resume",[
    ...opening,"wait 200ms","relaunch","expect view.page == 2","expect view.game.turn == -1",
    "tap 233 252",...reply,"relaunch","expect view.page == 2","tap 233 318","wait 1600ms",
    "expect view.lastTo == -1","expect view.game.board[52] == 1","expect view.game.turn == 1",
    "press back","wait 300ms","tap 233 384","wait 300ms","tap 233 384","wait 400ms","tap 233 131","wait 1500ms","expect view.page == 0","expect view.solo == false"
]);
const cases: [string,string,string[]][] = [
    ["knight-mate",position("8/8/8/7p/7P/Kbk5/1p6/8"),["expect view.game.board[57] == -2",'expect view.state == "Checkmate"']],
    ["save-queen",position("4k3/8/8/3q4/4P3/3P4/8/4K3"),["expect view.lastFrom == 27","expect view.lastTo != 34","expect view.lastTo != 36","expect view.lastTo != 29"]],
    ["avoid-stalemate",position("7k/8/8/8/8/1q6/8/K7"),['expect view.state != "Stalemate"']],
    ["middlegame",position("r3k2r/pppb1ppp/2np1q2/4p3/2B1P1b1/2NP1N2/PPP2PPP/R1BQ1RK1",12),["expect view.lastTo != -1"]]
];
for (const [name,setup,checks] of cases) {
    await play(name,[setup,"relaunch","expect view.page == 2","tap 233 318",...reply,...checks]);
}
