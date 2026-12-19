# Rooklight

Play local two-player chess on a Garmin fenix 9 Pro 51 mm. White plays from the bottom. The game lasts until you exit or start over after a result.

Tap a piece, then a marked square. Gold dots show legal destinations and red outlines show captures. Tap the selected piece or press BACK to cancel. To castle, move the king two squares. For promotion, tap the queen, rook, bishop or knight in the picker. Threefold repetition and the 50-move rule trigger automatic draws.

Press START to cycle from the tilted board to perspective, then overhead and back. UP goes straight overhead and DOWN goes to perspective. You can switch with a piece selected. As a move starts, the camera tilts and then returns to your chosen angle at landing. The knight jumps higher than other pieces. During castling the rook slides under the king. The app ignores taps and angle buttons during the move. The gold line at launch tracks camera loading.

## Build and replay

With Bun, MonkeyJump and the Connect IQ SDK installed, run these commands in the checkout.

```sh
mj build . --typecheck 3
mj test .
mj build . --release
bun demo.ts
```

If mj is not linked, set MJ to the absolute path of MonkeyJump's src/cli.ts and use `bun "$MJ"` for each mj command. The replay script reads MJ too. It records the Scandinavian Defence in all three views and switches camera during a fourth game. A fifth replay castles kingside. Open the animated PNGs in out/visuals. The script checks the selected square, destination and animation completion after each move.

## Rebuild the artwork

The watch build uses the committed PNGs and camera tables. To change the art, install Pillow in a Python environment and run the following from the project root with Blender 5.3.

```sh
mkdir -p out
blender -b -t 6 -P art/render.py
python3 art/pack.py
```

Cycles renders the empty board and a separate sheet of twelve pieces at each of 17 camera positions. The packer adds contact shadows, scales the pieces in two bands for perspective and writes the projected rank edges. The app uses those edges both to locate pieces and to map taps back to squares. Intermediate frames use smaller backgrounds. The three resting views use full resolution. Five extra Cycles renders look up from below the board for the reflections. The floor atlas combines them with softened silhouettes and contact shadows. During flight the app separates the shadow and reflection, moving both with the height of the piece. These effects are confined to the board plane. A piece cannot cast a shadow onto its neighbour.
