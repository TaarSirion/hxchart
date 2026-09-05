package hxchart.core.chart;

import hxchart.core.chart.InvalidationFlag;

/**
 * A mutable set of invalidation flags. The chart and the update pass use it to
 * coalesce changes: flags accumulate between frames and are consumed (cleared)
 * by a single update pass.
 */
class Invalidation {
	public var data:Bool = false;
	public var style:Bool = false;
	public var axes:Bool = false;
	public var layout:Bool = false;
	public var legend:Bool = false;

	public function new() {}

	/** Sets a flag. */
	public function mark(flag:InvalidationFlag):Void {
		switch (flag) {
			case Data:
				data = true;
			case Style:
				style = true;
			case Axes:
				axes = true;
			case Layout:
				layout = true;
			case Legend:
				legend = true;
		}
	}

	/** Sets all flags. */
	public function markAll():Void {
		data = true;
		style = true;
		axes = true;
		layout = true;
		legend = true;
	}

	/** Adds every flag that is set in `other`. */
	public function merge(other:Invalidation):Void {
		if (other.data) {
			data = true;
		}
		if (other.style) {
			style = true;
		}
		if (other.axes) {
			axes = true;
		}
		if (other.layout) {
			layout = true;
		}
		if (other.legend) {
			legend = true;
		}
	}

	/** Clears all flags. */
	public function clear():Void {
		data = false;
		style = false;
		axes = false;
		layout = false;
		legend = false;
	}

	/** True when any flag is set. */
	public function any():Bool {
		return data || style || axes || layout || legend;
	}

	/** Returns an independent copy. */
	public function copy():Invalidation {
		final result = new Invalidation();
		result.merge(this);
		return result;
	}

	public function toString():String {
		final parts:Array<String> = [];
		if (data) {
			parts.push("data");
		}
		if (style) {
			parts.push("style");
		}
		if (axes) {
			parts.push("axes");
		}
		if (layout) {
			parts.push("layout");
		}
		if (legend) {
			parts.push("legend");
		}
		return '[' + parts.join(", ") + ']';
	}
}