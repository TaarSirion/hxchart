package hxchart.core.tickinfo;

import hxchart.core.utils.DateTools;
import hxchart.core.utils.ArrayTools;

class DateTickInfo implements TickInfo {
	public var tickNum:Int;
	public var tickDist:Float;
	public var zeroIndex:Int;
	public var labels:Array<String>;
	public var useSubTicks:Bool;
	public var subTickNum:Int = 0;
	public var subLabels:Array<String>;
	public var subTicksPerPart:Int;

	public var min:Date;
	public var max:Date;
	public var daysPerMonth:Array<Int>;

	/**
	 * The actual tick dates. Needed for positioning data points on the axis.
	 */
	public var ticks:Array<Date>;

	/**
	 * Format used for the tick labels. See `haxe.DateTools.format` for the syntax.
	 */
	public var format:String;

	/**
	 * Create a new DateTickInfo.
	 * @param values Map with either `min`/`max` keys, or a `ticks` key with explicit tick dates.
	 * @param format Optional. Format for the tick labels. Defaults to `%Y-%m-%d`.
	 */
	public function new(values:Map<String, Array<Date>>, format:String = "%Y-%m-%d") {
		this.format = format;
		useSubTicks = false;
		subTicksPerPart = 0;
		subLabels = [];
		if (values.exists("min")) {
			min = values.get("min")[0];
		}
		if (values.exists("max")) {
			max = values.get("max")[0];
		}
		if (values.exists("ticks")) {
			var ticks:Array<Date> = values.get("ticks");
			ticks = ArrayTools.unique(ticks);
			ticks.sort((a, b) -> Reflect.compare(a.getTime(), b.getTime()));
			this.ticks = ticks;
			tickNum = ticks.length;
			zeroIndex = 0;
			tickDist = 0;
			setLabels([]);
			return;
		}
		calcTickNum();
		setLabels([]);
	}

	/**
	 * "Nice" day steps used to pick a tick interval that keeps the number of
	 * ticks at or below 16. Ordered from smallest to largest.
	 */
	final daySteps = [1, 2, 7, 14, 30, 60, 90, 180, 365, 730, 1460, 3650, 7300];

	public function calcTickNum():Void {
		daysPerMonth = DateTools.calcDaysBetween(min, max);
		var totalDays = 0;
		for (days in daysPerMonth) {
			totalDays += days;
		}

		var step = daySteps[daySteps.length - 1];
		for (s in daySteps) {
			if (Math.ceil(totalDays / s) <= 16) {
				step = s;
				break;
			}
		}
		tickDist = step;

		ticks = [];
		var current = min;
		while (current.getTime() <= max.getTime()) {
			ticks.push(current);
			current = DateTools.addDays(current, step);
		}
		tickNum = ticks.length;
		zeroIndex = 0;
	}

	public function setLabels(values:Array<String>):Void {
		labels = ticks.map(tick -> std.DateTools.format(tick, format));
	}
}
