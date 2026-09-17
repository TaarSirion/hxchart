# hxchart


`hxchart` is a library for creating charts. It is based on top of `haxeui` using its flexibility to allow easier creation of charts for different targets/backends.

It is still in early development and rather featureless, but will hopefully see a lot of development over the coming months.

For examples of charts look here: https://taarsirion.github.io/hxchart/

## Installation
```
haxelib install haxeui-core
haxelib install haxeui-html5
haxelib install hxchart
```

## Usage
```
import hxchart.haxeui.plot.Chart;
import haxe.ui.Toolkit;
import haxe.ui.HaxeUIApp;
public static function main() {
    var app = new HaxeUIApp();
    // A chart is defined declaratively through a ChartSpec. Axis types are
    // inferred from the data (Float -> linear, String -> categorical, Date -> date).
    var chart = new Chart({
        traces: [{
            type: scatter,          // scatter | line | bar | pie
            data: {                 // x/y values share their index; groups are optional
                x: [1, 2, 3],
                y: [1, 2, 3]
            }
        }]
    });
    chart.left = 0;
    chart.top = 0;
    chart.percentWidth = 100; // Using percentageWidth or Height allows for responsive charts.
    chart.height = 500;
    app.ready(function() {
        app.addComponent(chart);
        app.start();
    });
}
```

### ChartSpec
The spec is plain serializable data. `SpecTools.normalize` fills all defaults
(trace ids, axes, styling, groups, palette) in one place.

```
- traces:Array<TraceSpec<Tx, Ty>> One entry per trail.
    - type TrailTypes (scatter | line | bar | pie)
    - data:TrailData
        - x:Array<Tx>
        - y:Array<Ty>
        - ?groups:Array<String> When absent, pie slices are grouped per label and
          other charts use the single implicit group "1".
    - ?id:String Stable trace id; defaults to "trace_<index>". Must be unique.
    - ?style:TrailStyle
        - ?colorPalette:Array<Int> Colors to use. For simpler usage, use `ColorPalettes`.
        - ?alpha:StyleValue<Float> Global | PerPoint | PerGroup
        - ?size:StyleValue<Float>
        - ?positionOption:PositionOption (bars; defaults to `stacked`)
        - ?borderStyle:BorderStyle
        - ?innerRadius:Float Pie trails only: inner radius of the donut hole as a
          fraction of the outer radius (absent or 0 = a plain pie, clamped to 0.95).
    - ?axisIds:Array<String> Axes to use, in order [xAxis, yAxis].
- ?axes:Array<AxisSpec> Declared axes; absent axes are inferred from the data.
    - id:String Unique axis id, referenced by `axisIds`.
    - ?type:AxisTypes Inferred from the trace data when absent.
    - ?title / ?subTitle
    - ?rotation:Int Defaults to 0 (first axis) and 90 (second).
- ?layout:LayoutSpec
    - ?legend:LegendInfo
- ?interactions:Array<InteractionSpec> Defaults to [Tooltip]. Tooltip | Zoom | Brush | LegendToggle
```

Updating a chart later passes a new spec: `chart.update(spec)` (currently
rebuilds the chart; incremental updates are on the roadmap).

# Roadmap for features
- Add grouping for values and a legend displaying the grouping. 
    - Groups can be `String` or `Int` values. 
    - Each group will have a color by default.
    - Customizing options for group color, legend title, legend position, legend fontsize, legend fontfamily, legend border (style, size, color), legend margin, legend padding.
- Increase customizing options. 
- Change size and color of points depending on a weight
- Add linechart
- Repeat x or y values, depending on the larger array
- Add Histogram 
- Add piechart