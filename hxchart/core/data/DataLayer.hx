package hxchart.core.data;

import hxchart.core.utils.ArrayTools;
import hxchart.core.styling.TrailStyle;

/**
 * Structure for data that can be used in a chart. Each data point is represented
 * by one or multiple values.
 *
 * This means the same index in the arrays corresponds to the same data point. So `x[0]` and `y[0]` are two values of the same data point.
 *
 * `Tx`/`Ty` are `Float` (linear), `String` (categorical) or `Date` (date). The
 * axis type is derived from these type parameters.
 * @param x X values of the data.
 * @param y Y values of the data.
 * @param groups Optional group values. When absent, every data point defaults to the group `"1"` (see `getGroups`).
 */
@:structInit class TrailData<Tx, Ty> {
	public var x:Array<Tx>;
	public var y:Array<Ty>;
	@:optional public var groups:Array<String>;

	/**
	 * Returns the group values, lazily defaulting to `["1", ...]` (one entry per
	 * data point) when the `groups` field was not set.
	 */
	public function getGroups():Array<String> {
		if (groups == null) {
			groups = ArrayTools.repeat("1", x.length);
		}
		return groups;
	}
}

interface DataLayer<Tx, Ty> {
	public function setData(newData:TrailData<Tx, Ty>, style:TrailStyle):Void;
	public function positionData(style:TrailStyle):Void;
}
