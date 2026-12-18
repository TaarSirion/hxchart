package hxchart.core.styling;

import hxchart.core.styling.PositionOptions.PositionOption;

/**
 * Styling of a trail
 * @param colorPalette Color values in integer form. The length should be equal or greater than the length of `groups`. 
 * @param groups Mapping of groups from the data, 
 * @param positionOption Option on how to position data
 * @param size Optional. Set the size of points, pies etc.
 * @param alpha Optional. Alpha value of the color.
 * @param borderStyle Optional. Set this to use a border
 * @param markers Optional. Line trails only: draw a point marker at every data vertex. Defaults to off.
 * @param fillAlpha Optional. Alpha of the area fill for `positionOption: filled` line trails and for geo polygons. Defaults to 0.5.
 * @param innerRadius Optional. Pie trails only: inner radius of the donut hole as a fraction of the
 * outer radius. Absent or 0 draws a plain pie; values are clamped to `Pie.MAX_INNER_RADIUS` (0.95).
 * @param voteBarSpan Optional. Vote bars only: what the value axis spans. Defaults to `total`.
 * @param valueFormat Optional. Vote bars only: how the bar axis' tick labels are written, `count`
 * or `percent` of the active span. Defaults to `count`.
 * @param valueAxis Optional. Vote bars only: draw and style the value axis at the right edge.
 * Absent draws it with defaults; `{show: false}` leaves the plain plot.
 */
@:structInit class TrailStyle {
	@:optional public var colorPalette:Array<Int>;
	@:optional public var groups:Map<String, Int>;
	@:optional public var positionOption:PositionOption;
	@:optional public var size:StyleValue<Float>;
	@:optional public var alpha:StyleValue<Float> = Global(1);
	@:optional public var borderStyle:BorderStyle;
	@:optional public var markers:Null<Bool>;
	@:optional public var fillAlpha:Null<Float>;
	@:optional public var innerRadius:Null<Float>;
	@:optional public var voteBarSpan:Null<VoteBarSpan>;
	@:optional public var valueFormat:Null<ValueFormat>;
	@:optional public var valueAxis:Null<ValueAxisStyle>;
}

/**
 * Resolves a style value to a concrete value for a given data index and group index.
 * For `Global` the single value is returned; for `PerPoint` the value at `index`;
 * for `PerGroup` the value at `groupIndex` (defaults to 0).
 */
class TrailStyleTools {
	public static function resolve<T>(v:StyleValue<T>, index:Int, ?groupIndex:Int):T {
		return switch (v) {
			case Global(value): value;
			case PerPoint(values): values[index];
			case PerGroup(groupValues): groupValues[groupIndex != null ? groupIndex : 0];
		}
	}

	/**
	 * Inverse lookup of the group registry: the name registered at `groupIndex`.
	 * Returns an empty string when no name matches.
	 */
	public static function groupNameFor(groups:Map<String, Int>, groupIndex:Int):String {
		if (groups == null) {
			return "";
		}
		for (name => index in groups) {
			if (index == groupIndex) {
				return name;
			}
		}
		return "";
	}
}
