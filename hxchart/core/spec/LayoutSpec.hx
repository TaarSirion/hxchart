package hxchart.core.spec;

import hxchart.core.axis.AxisTitle;
import hxchart.core.legend.LegendInfo;

/**
 * Layout options of a `ChartSpec`.
 * @param legend Optional. Legend options; when absent no legend is used.
 * @param title Optional. Chart-level title, displayed top-center above the
 *   plot (only `text` is used at the chart level).
 * @param subTitle Optional. Chart-level subtitle, displayed below the title.
 */
@:structInit class LayoutSpec {
	@:optional public var legend:LegendInfo;
	@:optional public var title:AxisTitle;
	@:optional public var subTitle:AxisTitle;
}