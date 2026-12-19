# Rooklight

Play local two-player chess on a Garmin fenix 9 Pro 51 mm. White plays from the bottom. The game lasts until you exit or start over after a result.

Tap a piece, then a marked square. Gold dots show legal destinations and red outlines show captures. Tap the selected piece or press BACK to cancel. To castle, move the king two squares. For promotion, tap the queen, rook, bishop or knight in the picker. Threefold repetition and the 50-move rule trigger automatic draws.

The camera starts fixed. Press START to enable orbit. A move ending on files a through c turns the view toward the queenside. Files f through h turn it toward the kingside. Each move turns at most 12 degrees, stopping at 12 degrees either side of centre. The camera holds its heading on d and e. Its height and distance stay constant, and it stays at the new angle after landing.

Press START again to return to the fixed centre view. UP selects a fixed high view and DOWN selects fixed perspective. The gold line shows orbit frames loading. During a move the app ignores taps and camera buttons. Knights jump higher than other pieces and the rook slides under the king during castling.

## Checkmate

After the last move lands, the camera circles toward the losing king. The gold ring marks the last piece moved. The board darkens, the king falls and the winner appears. Tap anywhere or press BACK during the shot to skip straight to the result. Tap New game to reset. Checks, draws and stalemates keep the usual board view.

## Build and replay

With Bun, MonkeyJump and the Connect IQ SDK installed, run these commands in the checkout.

```sh
mj build . --typecheck 3
mj test .
mj build . --release
bun demo.ts
```

If mj is not linked, set MJ to the absolute path of MonkeyJump's src/cli.ts and use `bun "$MJ"` for each mj command. The replay script reads MJ too. It records the Scandinavian Defence in all three views and plays a fourth game with orbit enabled. A fifth replay castles kingside. Two more games end in checkmate. Run `bun demo.ts scholar fool` to record just those games and check that both can restart. Open the animated PNGs in out/visuals. The script checks the selected square, camera angle halfway through each move, destination and final camera angle.

## Rebuild the artwork

The watch build uses the committed PNGs and camera tables. To change the art, install Pillow in a Python environment and run the following from the project root with Blender 5.3.

```sh
mkdir -p out
blender -b -t 6 -P art/render.py
python3 art/pack.py
```

Cycles renders the empty board and twelve pieces from 17 horizontal orbit positions and two additional fixed views. The packer exports the projected corners and centres of every square and a back-to-front drawing order. The app uses those projections to draw highlights, place pieces and locate taps. Orbit frames share a fixed dial and colour palette. Five extra Cycles renders look up from below the board for the reflections. The floor atlas combines them with softened silhouettes and contact shadows. During flight the app separates the shadow and reflection, moving both with the height of the piece. These effects are confined to the board plane. A piece cannot cast a shadow onto its neighbour.

The finale uses the final position from the game. The watch projects the occupied squares and sorts the pieces by depth as the camera turns. The king falls in a separate Blender sequence. The result artwork uses Georgia and Arial Bold from the macOS Supplemental fonts folder. After changing the finale, add `-- --finale-only` to the Blender command to reuse existing board renders in out, then rerun the packer.
