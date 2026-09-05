package hxchart.core.spec;

import hxchart.core.legend.LegendInfo;

/**
 * Layout options of a `ChartSpec`.
 * @param legend Optional. Legend options; when absent no legend is used.
 */
@:structInit class LayoutSpec {
	@:optional public var legend:LegendInfo;
}