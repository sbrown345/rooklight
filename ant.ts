import { mkdirSync } from "node:fs";

const cli = process.env.MJ;
const prg = "bin/release/Rooklight.prg";
mkdirSync("out/visuals", { recursive: true });

function replay(name: string, steps: string[], record = false) {
    const command = record ? ["record", prg, "out/visuals/ant.mp4", "--frames", "900"] : ["run", prg];
    const result = Bun.spawnSync([...(cli ? ["bun", cli] : ["mj"]), ...command, "--peer", prg, steps.join("; ")]);
    const log = result.stdout.toString() + result.stderr.toString();
    if (result.exitCode !== 0) throw new Error(name + "\n" + log);
    console.log(name, log.split("\n").find(line => line.startsWith("recorded")) ?? "passed");
}

const setup = ["wait 1s", "tap 233 384", "wait 540ms", "2: tap 233 384", "wait 1s"];
const host = "tap 233 307";
const join = "2: tap 233 376";
const connected = ["wait 2500ms", "expect view.page == 0", "2: expect view.page == 0"];
replay("Different tables, cancel, join, wrong turn, disconnect and reconnect", [
    ...setup, "tap 351 238", host, join, "wait 4s", "expect view.page == 4", "2: expect view.page == 4",
    "2: press back", "2: tap 351 238", join, ...connected,
    "2: tap 251 309", "wait 400ms", "2: expect view.zoom == 1", "2: expect view.selected == -1",
    "press back", "wait 7s", "2: expect view.page == 5", "2: press back", join, host, ...connected,
    "2: press back", "wait 8s", "expect view.page == 5"
]);

replay("Keep a local game across an ANT game", [
    ...setup, "tap 233 131", "wait 1500ms", "tap 251 309", "wait 410ms", "tap 233 233", "wait 500ms",
    "tap 233 158", "wait 2s", "expect view.lastTo == 36", "press back", "tap 233 384", "tap 233 384",
    host, join, ...connected, "expect view.lastTo == -1", "press back", "press back", "press back",
    "expect view.page == 2", "press enter", "wait 1s", "expect view.game.board[36] == 1", "expect view.game.turn == -1"
]);

const game = [
    ...setup, "wait 500ms", "tap 351 238", "wait 900ms", "2: tap 351 238", "wait 1750ms", host, "wait 2400ms",
    join, ...connected, "wait 1s"
];
const moves: [number, number, number, string[]][] = [
    [52, 36, 1, ["251 309", "233 233", "233 158"]],
    [12, 28, -1, ["251 157", "233 233", "233 311"]],
    [61, 34, 3, ["289 340", "233 233", "177 248", "233 233"]],
    [1, 18, -2, ["140 126", "233 233", "326 311"]],
    [59, 31, 5, ["214 340", "233 233", "374 118"]],
    [6, 21, -2, ["325 126", "233 233", "188 311"]],
    [31, 13, 5, ["363 218", "289 157", "233 233"]]
];
for (const [i, [from, to, piece, taps]] of moves.entries()) {
    for (const [index, point] of taps.entries()) {
        if (index) game.push("wait 500ms");
        game.push((i % 2 ? "2: " : "") + "tap " + point);
    }
    game.push("wait 1500ms");
    for (const watch of ["", "2: "]) {
        game.push(watch + "until view.step == 16 3s", watch + "expect view.step == 16",
            watch + "expect view.lastFrom == " + from, watch + "expect view.lastTo == " + to,
            watch + "expect view.game.board[" + to + "] == " + piece, watch + "expect view.game.turn == " + (i % 2 ? 1 : -1));
    }
    game.push("wait 350ms");
}
for (const watch of ["", "2: "]) {
    game.push(watch + 'expect view.state == "Checkmate"', watch + "until view.finale.frame == 154 12s", watch + "expect view.finale.frame == 154");
}
game.push("wait 2s");
replay("Scholar’s mate", game, process.argv.includes("--record"));
