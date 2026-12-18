# hxchart-core

## 0.3.0

### Minor changes

- Add `hxchart.core.styling.ChartTheme`, the shared display theme moved out of `hxchart-haxeui` (where it was `hxchart.haxeui.colors.ChartTheme`). The class keeps its static `Int` fields and defaults; the package is `styling` rather than `colors` because core has no `colors/` folder and `styling/` already holds display-facing style types. Breaking import change: the old path is gone, so importers must use the core one.

### Patch changes

- Add `LegendInfo.nodeFontSize`, so a backend can size legend labels per chart.
- Clip bar geometry to the value axis tick span instead of the first and last generated ticks,
  so a zoomed domain no longer leaves an empty band at the plot edge. Add `trackStart` to vote-bar
  records and clip their tracks and bars to the current value domain, so panning or zooming cannot
  draw them past the track's start.

## 0.2.0

### Minor changes

- Add second y-axis (named `ValueAxis`) on the right-hand side of a chart. 
- Add the `voteBar` trail type: aggregate (value, category) pairs per category and label each horizontal bar on a right-edge value axis.

### Patch changes

- Rename inconsistent variables (from using the word trace, to using the word trail).