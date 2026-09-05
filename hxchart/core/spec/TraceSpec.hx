package hxchart.core.spec;

import hxchart.core.data.DataLayer.TrailData;
import hxchart.core.styling.TrailStyle;
import hxchart.core.trails.TrailTypes;

/**
 * One trail of a `ChartSpec`.
 * @param type The trail type to render.
 * @param data The trail data.
 * @param id Optional. Stable trace id; defaults to `"trace_<index>"`. Must be unique.
 * @param style Optional. Trail style; defaults are filled by `SpecTools.normalize`.
 * @param axisIds Optional. Axes this trace uses, in order `[xAxis, yAxis]`.
 *   Defaults to the first two declared axes (or the inferred `"x"`/`"y"` pair).
 */
@:structInit class TraceSpec<Tx, Ty> {
	public var type:TrailTypes;
	public var data:TrailData<Tx, Ty>;
	@:optional public var id:String;
	@:optional public var style:TrailStyle;
	@:optional public var axisIds:Array<String>;
}