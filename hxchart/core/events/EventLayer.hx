package hxchart.core.events;

import hxchart.core.utils.Point;
import hxchart.core.styling.BorderStyle;

/**
 * Per-trail custom hover/click hooks. The typed event flow lives in
 * `ChartEvent` / `EventBus`; these hooks remain for custom tooltip content.
 */
@:structInit class EventObject {
	/**
	 * Coordinates of the event object.
	 * Depending on the chart this can be multiple points, or only a single point.
	 */
	public var coords:Array<Point>;

	/**
	 * Values of the event object.
	 * Depending on the chart this information is split differently.
	 * 
	 * Scatter chart has x and y values, so Index 0 will be x and Index 1 will be y value.
	 */
	public var values:Array<Any>;

	public var color:Int;
	public var alpha:Float;
	public var border:BorderStyle;
	public var size:Float;
	@:optional public var render:Void->Any;
}

@:structInit class EventInfo {
	@:optional public var onHover:EventObject->EventObject;
	@:optional public var customHoverRender:Void->Any;
	@:optional public var onClick:EventObject->EventObject;
}
