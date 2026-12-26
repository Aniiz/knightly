# Knightly

[![Tests](https://github.com/Aniiz/knightly/actions/workflows/tests.yml/badge.svg)](https://github.com/Aniiz/knightly/actions/workflows/tests.yml) [![License MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Solve chess puzzles on your KDE Plasma 6 desktop or right from the panel. Play the built-in offline collection, the daily puzzle or a random challenge from Lichess. No account required.

[Download Knightly 1.1.0](demo/local.knightly.plasmoid) · [Watch the 1.1.0 demo](demo/Knightly.mp4)

<img src="demo/preview.gif" width="400" alt="A hint highlights a2, White drags the bishop to e6+, Black replies Kd8, and White solves the puzzle with Qf8#">

## Installation

For a quick install, download the `.plasmoid` file above and import it from Plasma’s **Add Widgets** menu. Search for **Knightly** and drag it to your desktop or panel.

To also register the icon in the widget picker, clone the repository and run the installer as your regular user.

```sh
git clone https://github.com/Aniiz/knightly.git
cd knightly
./install.sh
```

The script installs or updates the bundled package, adds the icon to your local hicolor theme and refreshes the KDE cache. If Plasma still shows an older version, log out and back in.

Knightly requires KDE Plasma 6 with Qt Quick, Qt SVG, Kirigami, KCMUtils and KQuickControls. The installer also uses `kpackagetool6` and `kbuildsycoca6`.

## How to play

See the [1.1.0 changelog](CHANGELOG.md) for new features. The demo shows how to use a hint and drag the bishop to start a mate in two.

1. Click a piece to see its legal moves. Dots mark empty squares and rings mark captures. Click the piece again to deselect it.
2. Click the destination square, or drag the piece there. If you miss the solution, try again. After a correct move, Knightly plays the opponent’s reply automatically.
3. For pawn promotions, choose a queen, rook, bishop or knight. Cancel to return to the previous position.

A coral glow marks a king in check. A red **#** marks checkmate. The status below the board also describes the position.

The opening puzzle [00sHx](https://lichess.org/training/00sHx) and 72 others work offline. **Offline** picks one of them, while **Daily** and **Random** ask Lichess. In a narrow widget these buttons show only icons. Hover over an icon to see its label. If a request fails, the current position stays on the board. Click the same button to retry. If Lichess reports a rate limit, wait a minute first.

The buttons at the bottom right offer more help.

- **Hint** highlights the piece to move without showing its destination.
- **Filter** limits the offline puzzles by rating, theme or both. It does not affect Daily or Random.
- **History** lists the last 50 puzzles you played. Click one to play it again from the start.

### Statistics

The bottom row shows **Started**, **Solved** and **Streak**. When space is limited, the chart button shows solved sessions over started sessions. For example, **7 / 10** means you solved seven of ten attempts. At the smallest widths, only the chart icon appears. Click it for all three values or hover for a summary.

- **Started** increases on the first legal move, even if the answer is wrong. Retrying a move in the same puzzle keeps the count unchanged.
- **Solved** increases once when you finish a puzzle. Replaying a puzzle from History starts a new attempt on the first legal move.
- **Streak** counts consecutive local calendar days with at least one solve. Solving several puzzles on one day counts as one day. After a missed day, the next solve starts a new streak of one.

History keeps the latest attempt for each of up to 50 distinct puzzles. Older attempts still count toward the totals.

### Settings and storage

To change the board colors, open the widget’s settings. The same page restores the original palette.

Each widget keeps its own totals, history and colors, which survive a Plasma restart. The current position stays in memory only. Closing the panel popup preserves it, but removing the widget or restarting Plasma ends the game.

## Uninstall

Remove Knightly from your desktop and panels, then run the following commands.

```sh
kpackagetool6 --type Plasma/Applet --remove local.knightly
rm -f "${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps/local.knightly.svg"
kbuildsycoca6 --noincremental
```

## Contributing

[Report a bug or suggest a feature](https://github.com/Aniiz/knightly/issues/new/choose). See the [contribution guide](CONTRIBUTING.md) for setup, tests and pull requests. Please follow our [code of conduct](CODE_OF_CONDUCT.md).

## Development

Each widget instance has a `PuzzleController` in `main.qml`. `PuzzleView` lays out the board and controls, including `PuzzleHistory`, `PuzzleFilters` and `PuzzleStats`. `LichessClient` handles requests and timeouts. `Board` maps clicks to squares. `Chess.js` uses chess.js to apply UCI moves. `Lichess.js` reconstructs the position from PGN, checks the FEN when available and validates the solution before replacing the current game. `OfflinePuzzles.js` holds the offline collection. `Puzzles.js` validates and filters puzzles. `Progress.js` updates the totals, streak and history, which are saved with the colors through `contents/config/main.xml`.

Run these commands from the repository root with Qt 6 and Python 3. Adjust the Qt paths for your distribution.

```sh
/usr/lib/qt6/bin/qmllint contents/ui/*.qml
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests
python3 package.py
```

The tests use local fixtures. Rebuild the package before installing your changes. The packaging script creates `demo/local.knightly.plasmoid` from `LICENSE`, `metadata.json` and `contents/`.

## Credits and licenses

- [Aniiz](https://github.com/Aniiz) created Knightly’s original code and SVG artwork, available under the [MIT license](LICENSE).
- [chess.js 1.0.0](https://github.com/jhlywa/chess.js) by Jeff Hlywa is distributed under [BSD-2-Clause](contents/ui/vendor/chess.LICENSE) and transpiled to ES2018 with esbuild for Qt.
- The offline puzzles come from the [Lichess puzzle database](https://database.lichess.org/#puzzles), released under [CC0](https://creativecommons.org/publicdomain/zero/1.0/). Online puzzles use the [Lichess API](https://lichess.org/api). Knightly is an independent project.
