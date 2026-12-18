package hxchart.core.spec;

import hxchart.core.data.DataLayer.TrailData;
import hxchart.core.events.EventLayer.EventInfo;
import hxchart.core.optimization.OptimizationInfo;
import hxchart.core.styling.TrailStyle;
import hxchart.core.trails.TrailTypes;

/**
 * One trail of a `ChartSpec`.
 * @param type The trail type to render.
 * @param data The trail data.
 * @param id Optional. Stable trail id; defaults to `"trail_<index>"`. Must be unique.
 * @param style Optional. Trail style; defaults are filled by `SpecTools.normalize`.
 * @param axisIds Optional. Axes this trail uses, in order `[xAxis, yAxis]`.
 *   Defaults to the first two declared axes (or the inferred `"x"`/`"y"` pair).
 * @param optimizationInfo Optional. Rendering optimization for large datasets
 *   (e.g. `optimGrid` for 100k+ points). See `OptimizationInfo`.
 * @param events Optional. Per-trail hover/click hooks. When `onHover` supplies
 *   `render` (or `customHoverRender` is set) its component becomes the tooltip
 *   content; otherwise the standard x/y/group tooltip is shown.
 */
@:structInit class TrailSpec<Tx, Ty> {
	public var type:TrailTypes;
	public var data:TrailData<Tx, Ty>;
	@:optional public var id:String;
	@:optional public var style:TrailStyle;
	@:optional public var axisIds:Array<String>;
	@:optional public var optimizationInfo:OptimizationInfo;
	@:optional public var events:EventInfo;
}
