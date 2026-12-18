package haxeui;

import haxe.Resource;
import haxe.ui.HaxeUIApp;
import haxe.ui.components.Label;
import haxe.ui.containers.HBox;
import haxe.ui.containers.ScrollView;
import haxe.ui.containers.VBox;
import haxe.ui.core.Component;
import haxe.ui.util.Color;
import hxchart.core.geo.GeoJson;
import hxchart.core.spec.ChartSpec;
import hxchart.core.spec.InteractionSpec;
import hxchart.core.styling.ChartTheme;
import hxchart.core.styling.PositionOptions.PositionOption;
import hxchart.core.styling.StyleValue;
import hxchart.core.styling.ValueFormat;
import hxchart.core.trails.TrailTypes;
import hxchart.haxeui.plot.Chart;
import js.Browser;
import js.html.Element;

class Demo {
  public static function main() {
    mount(Browser.document.body, true);
  }

  public static function mount(container:Element, showHeading:Bool = true) {
    applyTheme();
    final app = new HaxeUIApp({container: container});
    app.ready(function () {
      app.addComponent(page(showHeading));
      app.start();
    });
  }

  static function applyTheme() {
    ChartTheme.axisColor = 0x5b4a3d;
    ChartTheme.gridColor = 0xeadbca;
    ChartTheme.trackColor = 0xf6eadb;
    ChartTheme.textColor = 0x33261d;
    ChartTheme.panelBackground = 0xfffdf9;
    ChartTheme.panelBorder = 0xd8bfa8;
    ChartTheme.dimmedColor = 0xc9b5a3;
  }

  static function warmChart<Tx, Ty>(spec:ChartSpec<Tx, Ty>):Component {
    final palette = [0xf25c19, 0x8a4b2a, 0xfbc707, 0xf6871f, 0x5b4a3d, 0xffd7a8];
    for (trail in spec.trails) {
      if (trail.style == null) {
        trail.style = {};
      }
      if (trail.style.colorPalette == null) {
        trail.style.colorPalette = palette.copy();
      }
    }
    return new Chart(spec);
  }

  static function page(showHeading:Bool):Component {
    final scroll = new ScrollView();
    scroll.percentWidth = 100;
    scroll.percentHeight = 100;
    scroll.percentContentWidth = 100;
    scroll.styleString = "background-color: #fffdf9; border: 0;";

    final content = new VBox();
    content.percentWidth = 100;
    content.styleString = "padding: 24px; background-color: #fffdf9; vertical-spacing: 14px;";
    scroll.addComponent(content);

    if (showHeading) {
      content.addComponent(heading("HaxeUI chart demos", 28));
      content.addComponent(copy("The same ChartSpec powers every example. Hover for the default tooltip, use the wheel or drag to zoom, and double-click to reset."));
    }

    content.addComponent(section(
      "Scatter and axes",
      "Axis types and titles. The wheel and drag zoom both axes; the legend lists the groups.",
      [
        "new Chart({",
        "  axes: [{id: \"x\", title: {text: \"Quarter\"}}, {id: \"y\", title: {text: \"Revenue\"}}],",
        "  trails: [{",
        "    type: scatter,",
        "    data: {x: [...], y: [...], groups: [\"A\", \"B\"]},",
        "    style: {colorPalette: [0xf25c19, 0xfbc707]}",
        "  }],",
        "  layout: {legend: {useLegend: true, position: right}},",
        "  interactions: [Tooltip, Zoom(null)]",
        "})"
      ],
      [scatterChart()]
    ));

    content.addComponent(section(
      "Line and area",
      "Groups become separate lines. Filled lines close to the zero line; markers draw a point at every vertex.",
      [
        "trails: [{",
        "  type: line,",
        "  data: {x: [...], y: [...], groups: [\"New\", \"Expansion\"]},",
        "  style: {positionOption: PositionOption.filled, fillAlpha: 0.25, markers: true}",
        "}]"
      ],
      [lineChart()]
    ));

    content.addComponent(section(
      "Bars",
      "Stacked bars are the default. positionOption: PositionOption.layered(1.0) places the groups of each category side by side.",
      [
        "trails: [{",
        "  type: bar,",
        "  data: {x: [...], y: [...], groups: [\"Basic\", \"Pro\"]},",
        "  style: {positionOption: PositionOption.layered(1.0)}",
        "}]"
      ],
      [barChart(PositionOption.stacked), barChart(PositionOption.layered(1.0))]
    ));

    content.addComponent(section(
      "Pie and donut",
      "Pie slices are grouped by their label. innerRadius turns the pie into a donut and the legend can toggle slices.",
      [
        "trails: [{",
        "  type: pie,",
        "  data: {x: [52, 28, 13, 7], y: [\"iOS\", \"Android\", \"Other\", \"Desktop\"]},",
        "  style: {innerRadius: 0.55}",
        "}],",
        "layout: {legend: {useLegend: true, position: right}},",
        "interactions: [Tooltip, LegendToggle]"
      ],
      [pieChart(0.0), pieChart(0.55)]
    ));

    content.addComponent(section(
      "Vote bars",
      "Each category is one horizontal bar. Values are aggregated by category; valueAxis.format writes the labels as counts or percentages.",
      [
        "trails: [{",
        "  type: voteBar,",
        "  data: {x: [2.0, 4.0, 4.0], y: [\"bad\", \"neutral\", \"good\"]},",
        "  style: {valueAxis: {format: ValueFormat.percent}}",
        "}]"
      ],
      [voteBarChart(ValueFormat.percent), voteBarChart(ValueFormat.count)]
    ));

    content.addComponent(section(
      "Geo map",
      "GeoJSON polygons are projected with Equal Earth. The same trail supports tooltips and custom styling.",
      [
        "final data = GeoJson.toTrailData(haxe.Resource.getString(\"de.json\"));",
        "new Chart({",
        "  trails: [{type: geo, data: data, style: {positionOption: PositionOption.filled, fillAlpha: 0.45}}],",
        "  interactions: [Tooltip]",
        "})"
      ],
      [geoChart()],
      400
    ));

    content.addComponent(section(
      "Styling and groups",
      "StyleValue resolves Global, PerPoint and PerGroup values. A palette supplies one color per group.",
      [
        "style: {",
        "  size: PerPoint([6.0, 14.0, 9.0, 20.0]),",
        "  alpha: PerPoint([1.0, 0.8, 0.5, 0.3]),",
        "  borderStyle: {thickness: Global(2), color: PerPoint([0xf25c19, 0xfbc707])}",
        "}"
      ],
      [perPointChart(), groupedChart()]
    ));

    content.addComponent(section(
      "Layout and legend",
      "Chart-level titles sit above the plot. LegendToggle lets a click on a legend entry hide or show that group.",
      [
        "layout: {",
        "  title: {text: \"Revenue by plan\"},",
        "  subTitle: {text: \"2025 · active customers\"},",
        "  legend: {useLegend: true, position: right, title: {text: \"Plan\"}}",
        "},",
        "interactions: [Tooltip, LegendToggle]"
      ],
      [layoutChart()]
    ));

    content.addComponent(section(
      "Interactions and custom hover",
      "Zoom can be limited to one axis. The onHover hook may return any HaxeUI component as tooltip content.",
      [
        "events: {",
        "  onHover: function (event) {",
        "    event.render = () -> new Label();",
        "    return event;",
        "  }",
        "},",
        "interactions: [Tooltip]"
      ],
      [zoomXChart(), customHoverChart()]
    ));

    content.addComponent(copy("The API reference lists every spec field and interaction."));
    return scroll;
  }

  static function heading(text:String, size:Float):Label {
    final label = new Label();
    label.text = text;
    label.styleString = 'font-size: ${size}px; color: #33261d; font-weight: 700;';
    return label;
  }

  static function copy(text:String):Label {
    final label = new Label();
    label.text = text;
    label.wordWrap = true;
    label.styleString = "font-size: 12px; color: #8a7565; word-wrap: true;";
    return label;
  }

  static function codeLabel(text:String):Label {
    final label = new Label();
    label.text = text;
    label.percentWidth = 100;
    label.wordWrap = true;
    label.styleString = "font-family: monospace; font-size: 11px; color: #5b4a3d; background-color: #fbf3e8; border: 1px solid #eadbca; padding: 12px; word-wrap: true;";
    return label;
  }

  static function section(title:String, description:String, snippet:Array<String>, charts:Array<Component>, ?height:Float = 320):Component {
    final card = new VBox();
    card.percentWidth = 100;
    card.styleString = "background-color: #fffdf9; border: 1px solid #eadbca; border-radius: 10px; padding: 18px; vertical-spacing: 10px; margin-bottom: 16px;";

    final titleLabel = new Label();
    titleLabel.text = title;
    titleLabel.styleString = "font-size: 18px; color: #33261d; font-weight: 700;";
    card.addComponent(titleLabel);

    final descriptionLabel = new Label();
    descriptionLabel.text = description;
    descriptionLabel.wordWrap = true;
    descriptionLabel.styleString = "font-size: 12px; color: #8a7565; word-wrap: true;";
    card.addComponent(descriptionLabel);

    final row = new HBox();
    row.percentWidth = 100;
    row.height = height;
    row.styleString = "horizontal-spacing: 12px;";
    for (chart in charts) {
      chart.percentWidth = charts.length > 1 ? 49 : 100;
      chart.percentHeight = 100;
      chart.backgroundColor = Color.fromString("#fffdf9");
      row.addComponent(chart);
    }
    card.addComponent(row);
    card.addComponent(codeLabel(snippet.join("\n")));
    return card;
  }

  static function scatterChart():Component {
    return warmChart({
      axes: [
        {id: "x", title: {text: "Quarter"}},
        {id: "y", title: {text: "Revenue"}}
      ],
      trails: [{
        type: scatter,
        data: {
          x: [1.0, 2.0, 3.0, 1.0, 2.0, 3.0],
          y: [1.3, 2.0, 1.5, 2.6, 1.8, 3.1],
          groups: ["A", "A", "A", "B", "B", "B"]
        },
        style: {colorPalette: [0xf25c19, 0xfbc707]}
      }],
      layout: {legend: {useLegend: true, position: right, title: {text: "Series"}}},
      interactions: [Tooltip, Zoom(null)]
    });
  }

  static function lineChart():Component {
    return warmChart({
      trails: [{
        type: line,
        data: {
          x: [1.0, 2.0, 3.0, 4.0, 5.0, 1.0, 2.0, 3.0, 4.0, 5.0],
          y: [1.0, 2.2, 1.2, 2.8, 2.0, 1.6, 1.3, 2.4, 1.8, 2.7],
          groups: ["New", "New", "New", "New", "New", "Expansion", "Expansion", "Expansion", "Expansion", "Expansion"]
        },
        style: {
          colorPalette: [0xf25c19, 0x8a4b2a],
          positionOption: PositionOption.filled,
          fillAlpha: 0.25,
          markers: true
        }
      }],
      layout: {legend: {useLegend: true, position: right}},
      interactions: [Tooltip, Zoom(null)]
    });
  }

  static function barChart(positionOption:PositionOption):Component {
    return warmChart({
      trails: [{
        type: bar,
        data: {
          x: ["Q1", "Q2", "Q3", "Q4", "Q1", "Q2", "Q3", "Q4"],
          y: [180.0, 210.0, 240.0, 275.0, 120.0, 140.0, 165.0, 190.0],
          groups: ["Basic", "Basic", "Basic", "Basic", "Pro", "Pro", "Pro", "Pro"]
        },
        style: {
          colorPalette: [0xfbc707, 0xf6871f],
          positionOption: positionOption
        }
      }],
      layout: {legend: {useLegend: true, position: right}},
      interactions: [Tooltip, Zoom(null)]
    });
  }

  static function pieChart(innerRadius:Float):Component {
    return warmChart({
      trails: [{
        type: pie,
        data: {x: [52, 28, 13, 7], y: ["iOS", "Android", "Other", "Desktop"]},
        style: {
          colorPalette: [0xf25c19, 0x8a4b2a, 0xfbc707, 0x5b4a3d],
          innerRadius: innerRadius
        }
      }],
      layout: {legend: {useLegend: true, position: right}},
      interactions: [Tooltip, LegendToggle]
    });
  }

  static function voteBarChart(format:ValueFormat):Component {
    return warmChart({
      trails: [{
        type: voteBar,
        data: {x: [2.0, 4.0, 4.0], y: ["bad", "neutral", "good"]},
        style: {valueAxis: {format: format}}
      }],
      interactions: [Tooltip]
    });
  }

  static function geoChart():Component {
    final data = GeoJson.toTrailData(Resource.getString("de.json"));
    return warmChart({
      trails: [{
        type: geo,
        data: data,
        style: {
          colorPalette: [0xf25c19],
          positionOption: PositionOption.filled,
          fillAlpha: 0.4
        }
      }],
      interactions: [Tooltip]
    });
  }

  static function perPointChart():Component {
    return warmChart({
      trails: [{
        type: scatter,
        data: {x: [1.0, 2.0, 3.0, 4.0], y: [2.0, 1.0, 3.0, 2.5]},
        style: {
          size: PerPoint([6.0, 14.0, 9.0, 20.0]),
          alpha: PerPoint([1.0, 0.8, 0.5, 0.3]),
          borderStyle: {
            thickness: Global(2),
            color: PerPoint([0xf25c19, 0xfbc707, 0x8a4b2a, 0xffd7a8])
          }
        }
      }],
      interactions: [Tooltip]
    });
  }

  static function groupedChart():Component {
    return warmChart({
      trails: [{
        type: scatter,
        data: {
          x: [1.0, 2.0, 3.0, 1.5, 2.5, 3.5],
          y: [1.0, 2.0, 1.5, 3.0, 2.5, 1.5],
          groups: ["A", "A", "A", "B", "B", "B"]
        },
        style: {colorPalette: [0xf6871f, 0x8a4b2a]}
      }],
      layout: {legend: {useLegend: true, position: top}},
      interactions: [Tooltip]
    });
  }

  static function layoutChart():Component {
    return warmChart({
      trails: [{
        type: bar,
        data: {
          x: ["Q1", "Q2", "Q3", "Q4", "Q1", "Q2", "Q3", "Q4"],
          y: [180.0, 210.0, 240.0, 275.0, 120.0, 140.0, 165.0, 190.0],
          groups: ["Basic", "Basic", "Basic", "Basic", "Pro", "Pro", "Pro", "Pro"]
        },
        style: {
          colorPalette: [0xf25c19, 0x8a4b2a],
          positionOption: PositionOption.layered(1.0)
        }
      }],
      layout: {
        title: {text: "Revenue by plan"},
        subTitle: {text: "2025 · active customers"},
        legend: {useLegend: true, position: right, title: {text: "Plan"}}
      },
      interactions: [Tooltip, LegendToggle]
    });
  }

  static function zoomXChart():Component {
    return warmChart({
      axes: [{id: "x"}, {id: "y"}],
      trails: [{
        type: scatter,
        data: {x: [1.0, 2.0, 3.0, 4.0, 5.0], y: [1.0, 2.5, 2.0, 3.0, 1.5]}
      }],
      interactions: [Tooltip, Zoom(["x"])]
    });
  }

  static function customHoverChart():Component {
    return warmChart({
      trails: [{
        type: scatter,
        data: {x: [1.0, 2.0, 3.0], y: [2.0, 1.0, 3.0]},
        events: {
          onHover: function (event) {
            event.render = function () {
              final label = new Label();
              label.text = "Picked " + event.values[0] + ", " + event.values[1];
              return label;
            };
            return event;
          }
        }
      }],
      interactions: [Tooltip]
    });
  }
}
