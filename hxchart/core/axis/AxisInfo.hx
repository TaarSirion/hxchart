package hxchart.core.axis;

import hxchart.core.tickinfo.StringTickInfo;
import hxchart.core.tickinfo.NumericTickInfo;
import hxchart.core.tickinfo.DateTickInfo;
import haxe.Exception;
import hxchart.core.utils.Point;
import hxchart.core.utils.CompassOrientation;
import hxchart.core.styling.ValueFormat;
import hxchart.core.tickinfo.TickInfo;
import hxchart.core.data.ValueAccess.ValueAccess;
import hxchart.core.data.ValueAccess.ValueKind;
import hxchart.core.data.ValueAccess.ValueAccessFactory;

/**
 * Axis information. For each drawn axis.
 * Attention: The Axis object is a combination of multiple axis informations. Each axis information
 * draws a line on the canvas.
 * 
 * When supplying `values` beware of these differences based on `type`:
 * - linear: Only the first two values in the array will be used, to represent the min and max values of the axis.
 * - categorical: All values will be used.
 * 
 * The `setAxisInfo` function will try to automatically set the axis type, tick information and rotation. 
 * If no values are provided, it will throw an exception.
 * 
 * @param id ID of the axis.
 * @param rotation Rotation of the axis. Can be anything between 0 and 179. 0 is a horizontal axis, 90 is a vertical axis. 
 * Values equal or higher than 180 will be converted to 0-179. This happens to ensure no backwards drawn axes appear.
 * @param type Optional. Type of axis. The positioning of data depends on this. 
 * @param values Optional. Values the axis should have. Depending on the type, this will work differently.
 * @param tickInfo Optional. See hxchart.basics.axis.TickInfo for more information.
 * @param start Optional. The startpoint of the axis. This will get overwritten by the `positionStartPoint` function.
 * @param length Optional. The length of the drawn axis. This will get overwritten by the `positionStartPoint` function.
 * @param title Optional. A title for the drawn axis.
 * @param subTitle Optional. A subtitle for the drawn axis. Automatic positioning will place the subtitle centered below the title, 
 * before any rotation is applied to the title. This means it is possible for the subtitle to be not centered, after rotation.
 * @param tickMargin Optional. Margin in between ticks.
 * @param showZeroTick Optional. If the zero tick should be shown.
 * @param gridlines Optional. Whether ticks of this axis draw gridlines across
 *   the plot area. Defaults to shown; set `false` for a plain axis.
 * @param labelSide Optional. Side of the axis the tick labels are placed on.
 *   Rotation 90 defaults to `W`; a rotation-90 info with `E` becomes the
 *   value axis at the right edge of the plot area.
 * @param endMargin Optional. Horizontal axes only: inset at the far end of the
 *   tick span (the side opposite `tickMargin`). Defaults to `tickMargin`; the
 *   band between plot and right edge holds the value-axis labels.
 * @param showLine Optional. Whether this axis draws its line. Defaults to true.
 * @param showTicks Optional. Whether this axis draws its tick marks. Defaults
 *   to true; its labels still draw.
 * @param tickFormat Optional. How numeric tick labels are written. Defaults to
 *   the tick info's own text (`count`).
 * @param tickFormatTotal Optional. Total the `percent` format divides by.
 */
@:structInit class AxisInfo {
	public var id:String;
	@:optional public var tickInfo:TickInfo;
	@:optional public var type:AxisTypes;
	@:optional public var values:Array<Any> = [];
	public var rotation:Int;
	@:optional public var start:Point;
	@:optional public var end:Point;
	@:optional public var length:Null<Float>;
	@:optional public var showZeroTick:Null<Bool>;
	@:optional public var gridlines:Null<Bool>;
	@:optional public var title:AxisTitle;
	@:optional public var subTitle:AxisTitle;

	@:optional public var tickMargin:Float = 10;

	/** Side of the axis the tick labels are placed on. */
	@:optional public var labelSide:CompassOrientation;

	/** Horizontal axes: inset at the far end of the tick span. */
	@:optional public var endMargin:Null<Float>;

	/** Whether this axis draws its line. */
	@:optional public var showLine:Null<Bool>;

	/** Whether this axis draws its tick marks (labels still draw). */
	@:optional public var showTicks:Null<Bool>;

	/** How tick labels are written (count keeps the tick's text). */
	@:optional public var tickFormat:Null<ValueFormat>;

	/**
	 * Total the percent tick format divides by. A missing or zero total leaves
	 * the numeric labels as their tick info produced them.
	 */
	@:optional public var tickFormatTotal:Null<Float>;

	/**
	 * Internal, sticky layout decision: whether this axis' title reserves plot
	 * space. Taken once at creation against the default view; re-evaluating it
	 * per zoom/pan rebuild made the plot rect jump whenever the
	 * origin-crossing axis line moved across the threshold while dragging.
	 */
	@:optional public var titleReservation:Null<Bool>;

	/** Internal, sticky companion of `titleReservation` for the subtitle. */
	@:optional public var subTitleReservation:Null<Bool>;

	/**
	 * A rotation-90 info whose labels sit east of the line: the value axis. Its
	 * line is placed on the plot's right edge instead of the origin crossing.
	 */
	public function isValueAxis():Bool {
		return rotation == 90 && labelSide == E;
	}

	/**
	 * Inset at the far end of the tick span. Horizontal axes use `endMargin`
	 * (defaulting to `tickMargin`); every other axis insets by `tickMargin` on
	 * both ends.
	 */
	public function farTickMargin():Float {
		return rotation == 0 && endMargin != null ? endMargin : tickMargin;
	}

	/**
	 * Clamped length of the tick span between the near inset (`tickMargin`) and
	 * `farTickMargin()`. An `endMargin` at or beyond the axis length yields a
	 * zero-width plot instead of a negative span.
	 */
	public function tickSpanLength():Float {
		final axisLength = length != null ? length : 0.0;
		return Math.max(0, axisLength - tickMargin - farTickMargin());
	}

	public function setAxisInfo<T>(trailValues:Array<T>) {
		if (trailValues.length == 0 && values.length == 0) {
			throw new Exception("Cannot set AxisInfo without values.");
		}

		if (type == null) {
			var source:Array<Dynamic> = trailValues.length > 0 ? trailValues : values;
			if (source.length > 0 && Std.isOfType(source[0], Date)) {
				type = date;
			} else if (source.length > 0 && Std.isOfType(source[0], String)) {
				type = categorical;
			} else {
				type = linear;
			}
		}
		var moduloRotation = Math.round(Math.abs(rotation % 360));
		rotation = moduloRotation >= 180 ? moduloRotation - 180 : moduloRotation;
		if (tickInfo != null) {
			return;
		}

		var access = ValueAccessFactory.fromArray(trailValues, type);
		switch (type) {
			case linear:
				var min:Float = 0;
				var max:Float = 0;
				if (values != null && values.length >= 2) {
					min = values[0];
					max = values[1];
				} else {
					var dataValues = trailValues.copy();
					dataValues.sort(Reflect.compare);
					min = access.toNumber(dataValues[0]);
					max = access.toNumber(dataValues[dataValues.length - 1]);
				}
				tickInfo = new NumericTickInfo(["min" => [min], "max" => [max]]);
			case categorical:
				var dataValues:Array<String> = [];
				if (values == null || values.length == 0) {
					for (val in trailValues) {
						dataValues.push(access.toLabel(val));
					}
				} else {
					for (val in values) {
						dataValues.push(cast val);
					}
				}
				tickInfo = new StringTickInfo(dataValues);
			case date:
				var dataValues:Array<Date> = [];
				if (values == null || values.length == 0) {
					for (val in trailValues) {
						dataValues.push(access.toDate(val));
					}
				} else {
					for (val in values) {
						dataValues.push(cast val);
					}
				}
				dataValues.sort((a, b) -> Reflect.compare(a.getTime(), b.getTime()));
				tickInfo = new DateTickInfo(["min" => [dataValues[0]], "max" => [dataValues[dataValues.length - 1]]]);
				// Show the first (min) tick on date axes so the step size is visible.
				showZeroTick = true;
		}
	}
}
