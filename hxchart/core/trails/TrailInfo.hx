package hxchart.core.trails;

import hxchart.core.optimization.OptimizationInfo;
import haxe.Exception;
import hxchart.core.events.EventLayer.EventInfo;
import hxchart.core.axis.AxisInfo;
import hxchart.core.styling.TrailStyle;
import hxchart.core.data.DataLayer.TrailData;

/**
 * Information about a trail.
 * 
 * Beware `axisInfo` is mandatory for some types of trails:
 * - scatter
 * - bar
 * - vote bar (a linear x axis and a categorical y axis)
 * - geo (the pair provides the value types of the longitude/latitude data; no
 *   axis is drawn from it yet)
 * @param data The data that should be shown.
 * @param type Type of trail that should be used.
 * @param style Optional. Style of the trail. Beware, this will reset if an additional trail is added to the plot, to keep styling consistent.
 * @param axisInfo Optional. Information about the axes. Technically it is possible to give every trail their own axes, resulting in multiple sub-plots (currently not implemented).
 * @param valueAxisInfo Optional. The value axis drawn at the right edge of the plot area, one label per category. It is attached to the plot axis pair for drawing but is not part of the pair itself; the pair stays the zoom/pan unit.
 * @param optimizationInfo Optional. Drawing large amounts of data might need some kind of optimization, which can be set through this info. Be careful with the usage, as some options might result in a different looking plot/chart.
 */
@:structInit class TrailInfo<Tx, Ty> {
	public var data:TrailData<Tx, Ty>;
	public final type:TrailTypes;
	@:optional public var id:String;
	@:optional public var style:TrailStyle;
	@:optional public var axisInfo:Null<Array<AxisInfo>>;
	@:optional public var valueAxisInfo:Null<AxisInfo>;
	@:optional public var optimizationInfo:OptimizationInfo;
	@:optional public var events:EventInfo;

	public function validate() {
		switch (type) {
			case scatter | line | bar | voteBar | geo:
				if (data.x == null || data.y == null) {
					throw new Exception("No data available. Please set x and y on trailInfo.data.");
				}
				if (data.x.length != data.y.length) {
					throw new Exception("'x' and 'y' need to be the same length.");
				}
			case pie:
				if (data.x == null && data.y == null) {
					throw new Exception("No data available. Please set x and y on trailInfo.data.");
				}
		}
	}
}
