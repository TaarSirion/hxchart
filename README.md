# hxchart-core

`hxchart-core` is the backend-agnostic core of `hxchart`. It provides the declarative chart specification and the calculations behind a chart: axis inference, ticks, layout, legends, coordinates and trail geometry, hit testing and zooming.

It does not draw anything itself. Rendering backends consume the normalized chart — see `hxchart-haxeui` and `hxchart-js`.

It is still in early development and rather featureless, but will hopefully see a lot of development over the coming months.

For examples of charts look here: https://taarsirion.github.io/hxchart/

## Installation
```
haxelib install hxchart-core
```

## Usage
A chart is defined declaratively through a `ChartSpec`. Axis types are inferred
from the data (Float -> linear, String -> categorical, Date -> date), and
`SpecTools.normalize` fills in all defaults, returning the compile target that
renderers use.

```haxe
import hxchart.core.spec.ChartSpec;
import hxchart.core.spec.SpecTools;
import hxchart.core.trails.TrailTypes;

class Example {
    static function main() {
        var spec:ChartSpec<Float, Float> = {
            trails: [{
                type: scatter, // scatter | line | bar | voteBar | pie | geo
                data: {        // x/y values share their index; groups are optional
                    x: [1.0, 2.0, 3.0],
                    y: [1.0, 4.0, 9.0]
                }
            }]
        };
        var chart = SpecTools.normalize(spec);
        trace(chart.trails.length); // 1
    }
}
```

### ChartSpec
The spec is plain serializable data. `SpecTools.normalize` fills all defaults
(trail ids, axes, styling, groups, palette) in one place.

```
- trails:Array<TrailSpec<Tx, Ty>> One entry per trail.
    - type TrailTypes (scatter | line | bar | voteBar | pie | geo)
    - data:TrailData
        - x:Array<Tx>
        - y:Array<Ty>
        - ?groups:Array<String> When absent, pie slices are grouped per label,
          vote bars are grouped per category label and other charts use the
          single implicit group "1".
    - ?id:String Stable trail id; defaults to "trail_<index>". Must be unique.
    - ?style:TrailStyle
        - ?colorPalette:Array<Int> Colors to use. For simpler usage, use `ColorPalettes`.
        - ?alpha:StyleValue<Float> Global | PerPoint | PerGroup
        - ?size:StyleValue<Float>
        - ?positionOption:PositionOption (bars; defaults to `stacked`)
        - ?borderStyle:BorderStyle
        - ?innerRadius:Float Pie trails only: inner radius of the donut hole as a
          fraction of the outer radius (absent or 0 = a plain pie, clamped to 0.95).
        - ?voteBarSpan:VoteBarSpan Vote bars only: `total` (default) spans the
          combined value, `max` spans the largest category.
        - ?valueFormat:ValueFormat Vote bars only: how the bar axis' tick
          labels are written, `count` (default) or `percent` of the active span.
        - ?valueAxis:ValueAxisStyle Vote bars only: the right-edge value axis.
            - ?show:Bool Draw the axis (default true).
            - ?format:ValueFormat How its labels are written, `count` (default)
              or `percent` of the active span.
            - ?showLine:Bool Draw the axis line (default false, labels only).
            - ?showTicks:Bool Draw the tick marks (default false, labels only).
    - ?axisIds:Array<String> Axes to use, in order [xAxis, yAxis].
- ?axes:Array<AxisSpec> Declared axes; absent axes are inferred from the data.
    - id:String Unique axis id, referenced by `axisIds`.
    - ?type:AxisTypes Inferred from the trail data when absent.
    - ?title / ?subTitle
    - ?rotation:Int Defaults to 0 (first axis) and 90 (second).
- ?layout:LayoutSpec
    - ?legend:LegendInfo
- ?interactions:Array<InteractionSpec> Defaults to [Tooltip]. Tooltip | Zoom | Brush | LegendToggle
```

### Vote bar
A vote bar takes (value, category) pairs, sums the values per category and
draws one horizontal bar per category whose length is that category's share of
the combined value. Duplicate labels are summed, labels keep their order of
first appearance and each becomes a group with a palette colour and a legend
entry. A vote bar must be the only trail on its axes.

```haxe
var spec:ChartSpec<Float, String> = {
    trails: [{
        type: voteBar,
        data: {x: [2.0, 4.0, 4.0, 3.0], y: ["bad", "neutral", "good", "bad"]},
        style: {valueAxis: {format: ValueFormat.percent}} // 38.5 %, 30.8 %, 30.8 % of 13
    }]
};
```

The right-edge value axis labels each bar (`5`, `4`, `4` or the percentages);
`voteBarSpan: VoteBarSpan.max` makes the largest category fill the plot instead
of the combined value. The bar axis ticks are counts by default and can follow
the same shares through `valueFormat`; the axis always ends exactly at the
active span. Vote bars draw no gridlines, and every bar sits on a full-length
track with rounded corners.

Renderers expose `update(spec)`; the current backends rebuild the chart
(incremental updates are on the roadmap).

# Roadmap for features
- Add grouping for values and a legend displaying the grouping. 
    - Groups can be `String` or `Int` values. 
    - Each group will have a color by default.
    - Customizing options for group color, legend title, legend position, legend fontsize, legend fontfamily, legend border (style, size, color), legend margin, legend padding.
- Increase customizing options. 
- Change size and color of points depending on a weight
- Repeat x or y values, depending on the larger array
- Add Histogram 