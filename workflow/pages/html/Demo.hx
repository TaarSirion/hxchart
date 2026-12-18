package html;

import hxchart.core.data.DataLayer.TrailData;
import hxchart.core.geo.GeoJson;
import hxchart.core.legend.LegendPosition;
import hxchart.core.spec.ChartSpec;
import hxchart.core.spec.InteractionSpec;
import hxchart.core.styling.ChartTheme;
import hxchart.core.styling.PositionOptions.PositionOption;
import hxchart.core.styling.StyleValue;
import hxchart.core.styling.ValueFormat;
import hxchart.core.trails.TrailTypes;
import hxchart.js.plot.Chart;
import hxchart.js.render.RendererKind;
import js.Browser;
import js.html.Document;

class Demo {
  public static function main():Void {
    mountAll(Browser.document);
  }

  public static function mountAll(document:Document):Void {
    applyTheme();
    mount(document, "chart-scatter", scatterSpec());
    mount(document, "chart-date", dateSpec());
    mount(document, "chart-line", groupedLineSpec());
    mount(document, "chart-line-single", singleLineSpec());
    mount(document, "chart-bar-stacked", stackedBarSpec());
    mount(document, "chart-bar-grouped", groupedBarSpec());
    mount(document, "chart-pie", pieSpec());
    mount(document, "chart-donut", donutSpec());
    mount(document, "chart-vote-percent", voteBarPercentSpec());
    mount(document, "chart-vote-count", voteBarCountSpec());
    mount(document, "chart-geo", geoSpec());
    mount(document, "chart-styles", stylesSpec());
    mount(document, "chart-layout", layoutSpec());
    mount(document, "chart-zoom-x", zoomXSpec());
    mount(document, "chart-custom-hover", customHoverSpec());
    mount(document, "chart-svg", rendererSpec());
    mount(document, "chart-canvas", rendererSpec(), RendererKind.canvas);
    mount(document, "chart-webgl", rendererSpec(), RendererKind.webgl);
  }

  static function applyTheme():Void {
    ChartTheme.axisColor = 0x5b4a3d;
    ChartTheme.gridColor = 0xeadbca;
    ChartTheme.trackColor = 0xf6eadb;
    ChartTheme.textColor = 0x33261d;
    ChartTheme.panelBackground = 0xfffdf9;
    ChartTheme.panelBorder = 0xd8bfa8;
    ChartTheme.dimmedColor = 0xc9b5a3;
  }

  static function mount<Tx, Ty>(document:Document, id:String, spec:ChartSpec<Tx, Ty>, ?renderer:RendererKind):Void {
    final target = document.getElementById(id);
    if (target == null) {
      throw 'Missing chart slot: ' + id;
    }
    new Chart(withWarmPalette(spec), target, renderer);
  }

  static function withWarmPalette<Tx, Ty>(spec:ChartSpec<Tx, Ty>):ChartSpec<Tx, Ty> {
    final palette = [0xf25c19, 0x8a4b2a, 0xfbc707, 0xf6871f, 0x5b4a3d, 0xffd7a8];
    for (trail in spec.trails) {
      if (trail.style == null) {
        trail.style = {};
      }
      if (trail.style.colorPalette == null) {
        trail.style.colorPalette = palette.copy();
      }
    }
    return spec;
  }

  static function groupedData():TrailData<Float, Float> {
    return {
      x: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0],
      y: [3.0, 5.0, 2.0, 6.0, 4.0, 7.0],
      groups: ["Alpha", "Beta", "Gamma", "Alpha", "Beta", "Gamma"]
    };
  }

  static function scatterSpec():ChartSpec<Float, Float> {
    return {
      axes: [
        {id: "x", title: {text: "Quarter"}},
        {id: "y", title: {text: "Revenue"}}
      ],
      trails: [{
        type: scatter,
        data: {
          x: [1.0, 2.0, 3.0, 4.0, 1.0, 2.0, 3.0, 4.0],
          y: [2.0, 4.0, 3.0, 5.0, 3.0, 2.0, 5.0, 4.0],
          groups: ["A", "A", "A", "A", "B", "B", "B", "B"]
        }
      }],
      layout: {title: {text: "Revenue"}, legend: {useLegend: true, position: right}},
      interactions: [Tooltip, Zoom(null)]
    };
  }

  static function dateSpec():ChartSpec<Date, Float> {
    return {
      trails: [{
        type: scatter,
        data: {
          x: [
            new Date(2025, 0, 1, 0, 0, 0),
            new Date(2025, 0, 5, 0, 0, 0),
            new Date(2025, 0, 9, 0, 0, 0),
            new Date(2025, 0, 14, 0, 0, 0),
            new Date(2025, 0, 20, 0, 0, 0),
            new Date(2025, 0, 28, 0, 0, 0)
          ],
          y: [2.0, 4.0, 1.5, 3.0, 5.0, 2.5]
        }
      }],
      layout: {title: {text: "Daily sessions"}},
      interactions: [Tooltip, Zoom(["x"])]
    };
  }

  static function groupedLineSpec():ChartSpec<Float, Float> {
    return {
      trails: [{
        type: line,
        data: {
          x: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0],
          y: [2.0, 5.0, 3.0, 7.0, 6.0, 9.0, 4.0, 3.0, 6.0, 5.0, 8.0, 7.0],
          groups: ["New", "New", "New", "New", "New", "New", "Expansion", "Expansion", "Expansion", "Expansion", "Expansion", "Expansion"]
        },
        style: {size: Global(3.0), alpha: Global(0.9)}
      }],
      layout: {legend: {useLegend: true}},
      interactions: [Tooltip, Zoom(null)]
    };
  }

  static function singleLineSpec():ChartSpec<Float, Float> {
    return {
      trails: [{
        type: line,
        data: {x: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0], y: [1.0, 3.0, 2.0, 4.0, 3.5, 5.0]},
        style: {size: Global(2.5)}
      }],
      layout: {title: {text: "Single series"}},
      interactions: [Tooltip, Zoom(null)]
    };
  }

  static function barData():TrailData<String, Float> {
    final categories = ["Q1", "Q2", "Q3", "Q4"];
    final groups = ["Alpha", "Beta"];
    return {
      x: categories.concat(categories),
      y: [180.0, 210.0, 240.0, 275.0, 120.0, 140.0, 165.0, 190.0],
      groups: [for (index in 0...8) groups[index < 4 ? 0 : 1]]
    };
  }

  static function stackedBarSpec():ChartSpec<String, Float> {
    return {
      trails: [{type: bar, data: barData()}],
      layout: {legend: {useLegend: true}},
      interactions: [Tooltip, Zoom(null)]
    };
  }

  static function groupedBarSpec():ChartSpec<String, Float> {
    return {
      trails: [{
        type: bar,
        data: barData(),
        style: {positionOption: PositionOption.layered(1.0)}
      }],
      layout: {legend: {useLegend: true}},
      interactions: [Tooltip, Zoom(null)]
    };
  }

  static function pieSpec():ChartSpec<String, Float> {
    return {
      trails: [{type: pie, data: {x: ["Alpha", "Beta", "Gamma"], y: [45.0, 32.0, 23.0]}}],
      layout: {legend: {useLegend: true}},
      interactions: [Tooltip, LegendToggle]
    };
  }

  static function donutSpec():ChartSpec<String, Float> {
    return {
      trails: [{
        type: pie,
        data: {x: ["Alpha", "Beta", "Gamma"], y: [45.0, 32.0, 23.0]},
        style: {innerRadius: 0.5}
      }],
      layout: {legend: {useLegend: true}},
      interactions: [Tooltip, LegendToggle]
    };
  }

  static function voteBarData():TrailData<Float, String> {
    return {x: [2.0, 4.0, 4.0, 3.0], y: ["bad", "neutral", "good", "bad"]};
  }

  static function voteBarPercentSpec():ChartSpec<Float, String> {
    return {
      trails: [{
        type: voteBar,
        data: voteBarData(),
        style: {valueFormat: ValueFormat.percent, valueAxis: {format: ValueFormat.percent}}
      }],
      layout: {legend: {useLegend: true}}
    };
  }

  static function voteBarCountSpec():ChartSpec<Float, String> {
    return {
      trails: [{type: voteBar, data: voteBarData()}],
      layout: {legend: {useLegend: true}}
    };
  }

  static function geoSpec():ChartSpec<Float, Float> {
    return {
      trails: [{
        type: geo,
        data: GeoJson.toTrailData(haxe.Resource.getString("de.json")),
        style: {
          fillAlpha: 0.55,
          borderStyle: {color: Global(0x5b4a3d), thickness: Global(0.8), alpha: Global(0.8)}
        }
      }],
      layout: {
        title: {text: "Germany — federal states"},
        subTitle: {text: "16 states · Equal Earth projection"}
      },
      interactions: [Tooltip]
    };
  }

  static function stylesSpec():ChartSpec<Float, Float> {
    return {
      trails: [{
        type: scatter,
        data: {
          x: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0],
          y: [4.0, 6.0, 5.0, 7.0, 5.0, 8.0, 6.0, 9.0, 7.0],
          groups: ["Alpha", "Beta", "Gamma", "Alpha", "Beta", "Gamma", "Alpha", "Beta", "Gamma"]
        },
        style: {
          size: PerPoint([3.0, 4.0, 5.0, 5.0, 6.0, 7.0, 7.0, 8.0, 9.0]),
          alpha: PerGroup([0.4, 0.7, 1.0]),
          borderStyle: {color: Global(0x5b4a3d), thickness: Global(1.0)}
        }
      }],
      layout: {legend: {useLegend: true}},
      interactions: [Tooltip, Zoom(null)]
    };
  }

  static function layoutSpec():ChartSpec<Float, Float> {
    return {
      trails: [{type: scatter, data: groupedData()}],
      layout: {
        title: {text: "Quarterly revenue"},
        subTitle: {text: "by region · in thousands"},
        legend: {useLegend: true, position: right, title: {text: "Region"}}
      },
      interactions: [Tooltip, LegendToggle]
    };
  }

  static function zoomXSpec():ChartSpec<Float, Float> {
    return {
      axes: [{id: "x"}, {id: "y"}],
      trails: [{
        type: scatter,
        data: {x: [1.0, 2.0, 3.0, 4.0, 5.0], y: [1.0, 2.5, 2.0, 3.0, 1.5]}
      }],
      interactions: [Tooltip, Zoom(["x"])]
    };
  }

  static function customHoverSpec():ChartSpec<Float, Float> {
    return {
      trails: [{
        type: scatter,
        data: {x: [1.0, 2.0, 3.0], y: [2.0, 1.0, 3.0]},
        events: {
          onHover: function (event) {
            event.render = function () {
              final node = Browser.document.createElement("div");
              node.textContent = "Picked " + Std.string(event.values[0]) + ", " + Std.string(event.values[1]);
              return node;
            };
            return event;
          }
        }
      }],
      interactions: [Tooltip]
    };
  }

  static function rendererSpec():ChartSpec<Float, Float> {
    return {
      trails: [{
        type: scatter,
        data: {
          x: [for (index in 0...30) index * 1.0],
          y: [for (index in 0...30) Math.sin(index * 0.45) * 5.0 + 10.0]
        }
      }],
      layout: {title: {text: "SVG · Canvas · WebGL"}},
      interactions: [Tooltip, Zoom(null)]
    };
  }
}
