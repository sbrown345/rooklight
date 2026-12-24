# Rooklight

Play chess offline on a Garmin fenix 9 Pro 51 mm. Tap **Play solo** or press START to play White against the watch. Choose **Two players** and then **Same watch** to share a board, or play on two watches over ANT. White plays from the bottom.

The watch considers legal replies in small batches. The gold bar under Thinking shows its progress. It looks for immediate mates, material gains and threats, and varies its choice among close moves. It can miss longer combinations.

## Connect two watches over ANT

[![White chooses a queen move while Black waits on the second watch](assets/rooklight-ant.png)](assets/rooklight-ant.mp4)

[Watch two simulated watches connect and play through Scholar’s mate (42-second MP4)](assets/rooklight-ant.mp4)

1. Open **Two players** on both watches.
2. Use **−** and **+** to choose the same table number on both. Pick a different number for each nearby game.
3. Tap **Host as White** on one watch and **Join as Black** on the other. White moves first.

Each watch accepts moves only for its own colour. Both show the last move and whose turn it is. The table number is public. Anyone nearby with Rooklight can try to join an open table.

To cancel or leave, press BACK with no piece selected. If the connection drops, go back to the table screen on both watches and start a new match. ANT games have no undo or saved position. Your previous solo or same-watch game stays saved.

## Playing a game

Tap near a piece to select it. When multiple movable pieces sit close together, the board zooms in 2.5× with gold frames around movable pieces so each square is easy to tap. Once a piece is selected, the view automatically frames its legal destinations up close when they fit on screen, or shows the full board and zooms in if you tap a crowded area of moves. Empty destinations show labelled gold badges and captures show bold red outlines. Tap **Full board** to zoom back out while keeping a piece selected, or tap the selected piece or press BACK to cancel. You can also step through zoomed pieces or legal destinations with UP and DOWN and confirm with START. To castle, move the king two squares. For promotion, tap the queen, rook, bishop or knight in the picker. Threefold repetition and the 50-move rule trigger automatic draws.

In solo and same-watch games, press BACK with no piece selected to pause. The pause menu lets you resume, undo one turn or start a new game. In solo play, undo takes back your last move and the watch’s reply. Press BACK again on the pause menu to exit. The watch saves one unfinished game after each move, including the undo position. Reopen Rooklight and tap Resume to continue. Starting another solo or same-watch game replaces the previous save.

The camera starts fixed. Press START to enable orbit. A move ending on files a through c turns the view toward the queenside. Files f through h turn it toward the kingside. Each move turns at most 12 degrees, stopping at 12 degrees either side of centre. The camera holds its heading on d and e. Its height and distance stay constant, and it stays at the new angle after landing.

Press START again to return to the fixed centre view. UP selects a fixed high view and DOWN selects fixed perspective. The gold line shows orbit frames loading. During a move the app ignores taps and camera buttons. Knights jump higher than other pieces and the rook slides under the king during castling.

A piece lands with a soft knock and a short buzz, firmer for a capture and double for check. They follow the watch’s own Tones and Vibration settings.

## Special moves

Captures by or of a queen zoom in on the exchange. Promotions play in slow motion. Tap or press BACK to skip either close-up. Checkmate takes priority when the move ends the game.

## Checkmate

After the last move lands, the camera circles toward the losing king. The gold ring marks the last piece moved. The board darkens, the king falls and the winner appears. Tap anywhere or press BACK during the shot to skip straight to the result. Tap New game to reset or return to table selection after an ANT game. Checks, draws and stalemates keep the usual board view.

<p align="center">
  <a href="assets/queen.mp4"><picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="assets/queen.png">
    <img src="assets/queen-preview.png" width="39%" alt="A queen takes a pawn and a knight takes the queen.">
  </picture></a>
  <a href="assets/orbit.mp4"><picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="assets/orbit.png">
    <img src="assets/orbit-preview.png" width="39%" alt="The camera circles the board and closes in on the losing king.">
  </picture></a>
</p>

[Queen exchange](assets/queen.mp4) · [White wins](assets/orbit.mp4) · [Black wins](assets/black-wins.mp4) · MP4 recordings from [monkeyjump](https://github.com/sbrown345/monkeyjump).

## Build and replay

With Bun, [MonkeyJump](https://github.com/sbrown345/monkeyjump) and the Connect IQ SDK installed, run these commands in the checkout.

```sh
mj build . --typecheck 3
mj test .
mj build . --release
bun demo.ts
bun solo.ts
bun ant.ts
```

`mj web . out/rooklight.html --build --debug` makes a page with DevTools tabs of the game's own. **Opponent** shows every move the watch weighs and why it picked one, **Threats** shows which pieces are in danger and where a selected piece is safe, and **Picture** pulls the flat pictures that make the board apart.

If mj is not linked, set MJ to the absolute path of MonkeyJump’s src/cli.ts and use `bun "$MJ"` for each mj command. The Bun scripts read MJ.

`bun ant.ts` runs two release builds in Monkeyjump. It tests table selection, turns, disconnects, a saved local game and Scholar’s mate on both watches. With FFmpeg on PATH, `bun ant.ts --record` also saves both screens to `out/visuals/ant.mp4`. The radio in these tests is simulated.

`bun demo.ts` records nine two-player replays. Use `bun demo.ts queen promotion scholar fool` for the close-ups and both checkmate endings. The replays check the selected square, camera angle, destination and special move results. Open the animated PNGs in out/visuals.

`bun solo.ts` records a game against the watch, tests closing during a reply and undoing after relaunch, and checks tactical positions. It uses the release app’s normal frame callbacks for longer searches, since running an entire search in a single test callback can trip the watchdog.

## Rebuild the artwork

The watch build uses the committed PNGs and camera tables. To change the art, install Pillow in a Python environment and run the following from the project root with Blender 5.3.

```sh
mkdir -p out
blender -b -t 6 -P art/render.py
python3 art/pack.py
```

Cycles renders the empty board and twelve pieces from 17 horizontal orbit positions and two additional fixed views. The packer exports the projected corners and centres of every square and a back-to-front drawing order. The app uses those projections to draw highlights, place pieces and locate taps. Orbit frames share a fixed dial and colour palette. The high, classic and low views each have an underside render for reflections. The floor atlas combines them with softened silhouettes and contact shadows. During flight the app separates the shadow and reflection, moving both with the height of the piece. These effects are confined to the board plane. A piece cannot cast a shadow onto its neighbour.

The finale uses the final position from the game. The watch projects the occupied squares and sorts the pieces by depth as the camera turns. The 90-step camera sweep samples 25 angles in each direction. The falling king uses 49 Blender poses. The packer trims transparent borders and records the offsets and timing in source/FinaleFrames.mc. The result artwork uses Georgia and Arial Bold from the macOS Supplemental fonts folder. After changing the finale, add `-- --finale-only` to the Blender command to reuse existing board renders in out, then rerun the packer.

## Licence

The code and artwork are under the [MIT License](LICENSE). The repo holds no third-party models, textures, engine code or font files. The Blender script in `art/` builds the board and pieces from basic shapes, and `source/Chess.mc` and `source/Bot.mc` hold the rules and the opponent. The lettering in the menu and result images was drawn with Georgia and Arial Bold, which are not included.
