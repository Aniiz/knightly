# Contributing to Knightly

[Browse open issues](https://github.com/Aniiz/knightly/issues) or open one to discuss a feature before starting a large change. A comment on an issue helps others avoid duplicating work. Small fixes and documentation improvements are welcome directly as pull requests.

## Set up a development copy

Fork the repository, clone your fork and create a branch from the latest `main`. On Arch Linux, install the same dependencies used by CI.

```sh
sudo pacman -Syu --needed git python qt6-declarative qt6-svg kirigami libplasma kpackage kcmutils kdeclarative
```

On other distributions, install Qt 6 with Qt Quick, Qt Test, SVG and the QML tools, plus the Kirigami, KCMUtils, KQuickControls and Plasma 6 QML modules. Adjust the Qt binary paths below as needed.

## Verify your change

From the project root, run the checks used by GitHub Actions.

```sh
/usr/lib/qt6/bin/qmllint contents/ui/*.qml
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software /usr/lib/qt6/bin/qmltestrunner -input tests
python3 tests/check_release.py
python3 package.py
python3 -m zipfile -t demo/local.knightly.plasmoid
```

The release check requires Git history, release tags and `kpackagetool6`. It compares each of the last two tagged downloads with its own source files and version, then installs the older package and upgrades it in a temporary profile. On a `vX.Y.Z` tag push, the pushed tag is the target. On branches and pull requests, the check uses the latest stable tag reachable from the current commit. The next step builds the development archive separately.

Add a regression test for a bug or cover the new behavior in the relevant `tests/tst_*.qml` file. Use local fixtures for Lichess responses so tests work offline. To run one suite, replace `tests` after `-input` with a path such as `tests/tst_PuzzleController.qml`.

For interface changes, try the rebuilt package on a Plasma 6 desktop and in the panel. Play the offline puzzle, close and reopen the popup mid-game and check that the position survives. Resize the widget from wide to narrow. Check that the full statistics line changes to a solved/started ratio and then to a chart icon. Open the chart button and compare all three values with the wide view. Include screenshots and mention any checks you could not run.

## Submit a pull request

Commit the source and tests on your branch. Leave the generated `demo/local.knightly.plasmoid` out of regular changes so it stays aligned with the published release. Push to your fork and open a pull request against `Aniiz/knightly:main`. Link the issue if available. A maintainer reviews the change and CI results before merging.

By contributing original work, you agree to license it under the [MIT license](LICENSE). Preserve third-party attribution and licenses.
