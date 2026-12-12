package hxchart.core.styling;

/**
 * Styling of the value axis drawn for a vote bar.
 *
 * @param show Whether to draw the axis at the plot's right edge. Defaults to true.
 * @param format How its labels are written, `count` or `percent` of the active span.
 * @param showLine Whether the axis line is drawn. Defaults to false, so only the labels show.
 * @param showTicks Whether the tick marks are drawn. Defaults to false, so only the labels show.
 */
@:structInit class ValueAxisStyle {
	@:optional public var show:Null<Bool>;
	@:optional public var format:Null<ValueFormat>;
	@:optional public var showLine:Null<Bool>;
	@:optional public var showTicks:Null<Bool>;
}
