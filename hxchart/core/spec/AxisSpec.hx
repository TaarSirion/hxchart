package hxchart.core.spec;

import hxchart.core.axis.AxisTitle;
import hxchart.core.axis.AxisTypes;

/**
 * One axis of a `ChartSpec`, referenced by traces through `TraceSpec.axisIds`.
 * @param id Unique axis id.
 * @param type Optional. Inferred from the trace data when absent.
 * @param title Optional. Title displayed at the axis.
 * @param subTitle Optional. Subtitle displayed at the axis.
 * @param rotation Optional. Defaults to 0 for the first axis and 90 for the second.
 * @param gridlines Optional. Whether the axis ticks draw gridlines across the
 *   plot area. Defaults to shown; set `false` for a plain axis.
 */
@:structInit class AxisSpec {
	public var id:String;
	@:optional public var type:Null<AxisTypes>;
	@:optional public var title:AxisTitle;
	@:optional public var subTitle:AxisTitle;
	@:optional public var rotation:Null<Int>;
	@:optional public var gridlines:Null<Bool>;
}