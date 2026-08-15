package hxchart.core.events;

import hxchart.core.utils.Point;
import hxchart.core.styling.BorderStyle;

@:structInit class EventHandler {
	@:optional public var hoverHandlers:Array<Any->Void>;
	@:optional public var clickHandlers:Array<Any->Void>;

	public function new() {
		hoverHandlers = [];
		clickHandlers = [];
	}
}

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
