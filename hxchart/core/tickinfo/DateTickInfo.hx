package hxchart.core.tickinfo;

import hxchart.core.utils.DateTools;
import hxchart.core.utils.ArrayTools;

private enum DateUnit {
	hour;
	day;
	month;
	year;
}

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

	/** Last calendar unit chosen (zoom/pan keep the step via these). */
	var lastUnit:DateUnit = day;
	/** Last step count chosen, in `lastUnit` calendar units. */
	var lastCount:Int = 1;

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
	 * Target maximum number of ticks for an automatically calculated axis.
	 * Kept low because date labels are wide and too many ticks clutter the axis.
	 */
	final targetTicks:Int = 10;

	/**
	 * "Nice" multipliers used to round a raw step up to a pleasant interval.
	 */
	static final niceCounts = [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000, 10000];

	public function calcTickNum():Void {
		daysPerMonth = DateTools.calcDaysBetween(min, max);
		final step = chooseStep(min.getTime(), max.getTime(), false, null);
		lastUnit = step.unit;
		lastCount = step.count;
		ticks = generateTicksRange(min, max, step.unit, step.count);
		tickDist = step.count;
		tickNum = ticks.length;
		zeroIndex = 0;
	}

	/**
	 * Creates a DateTickInfo covering the given ms domain (zoom/pan). A pan
	 * keeps the step of the tick info being panned, a zoom recomputes it from
	 * the new span — mirroring `NumericTickInfo.forDomain`.
	 * @return A fresh DateTickInfo whose `ticks` span [minMs, maxMs].
	 */
	public static function forDomain(minMs:Float, maxMs:Float, event:DomainEvent, ?previous:DateTickInfo):DateTickInfo {
		final pan = event == DomainEvent.PanDomain && previous != null;
		final info = new DateTickInfo(["min" => [Date.fromTime(minMs)], "max" => [Date.fromTime(maxMs)]],
			previous != null ? previous.format : "%Y-%m-%d");
		final step = chooseStep(minMs, maxMs, pan, previous);
		info.lastUnit = step.unit;
		info.lastCount = step.count;
		info.ticks = generateTicksRange(info.min, info.max, step.unit, step.count);
		info.tickDist = step.count;
		info.tickNum = info.ticks.length;
		info.zeroIndex = 0;
		info.labels = [for (t in info.ticks) std.DateTools.format(t, info.format)];
		return info;
	}

	/**
	 * Selects a calendar unit + step count for a range. On a pan with a known
	 * previous step, that step is kept so the tick spacing does not jump.
	 */
	static function chooseStep(minMs:Float, maxMs:Float, pan:Bool, ?previous:DateTickInfo):{unit:DateUnit, count:Int} {
		if (pan && previous != null) {
			return {unit: previous.lastUnit, count: previous.lastCount};
		}
		final rangeMs = maxMs - minMs;
		var unit:DateUnit;
		var unitMs:Float;
		if (rangeMs < 2 * 86400000) {
			unit = hour;
			unitMs = 3600000;
		} else if (rangeMs < 60 * 86400000) {
			unit = day;
			unitMs = 86400000;
		} else if (rangeMs < 730 * 86400000) {
			unit = month;
			unitMs = 30.44 * 86400000;
		} else {
			unit = year;
			unitMs = 365.25 * 86400000;
		}
		final rawStepMs = rangeMs / 10; // ~targetTicks
		final count = niceCount(Std.int(Math.max(1, Math.ceil(rawStepMs / unitMs))));
		return {unit: unit, count: count};
	}

	static function niceCount(value:Int):Int {
		for (n in niceCounts) {
			if (n >= value) {
				return n;
			}
		}
		return niceCounts[niceCounts.length - 1];
	}

	/** Generates a "nice" tick date list covering [minD, maxD] at `unit`/`count`. */
	static function generateTicksRange(minD:Date, maxD:Date, unit:DateUnit, count:Int):Array<Date> {
		var result = [];
		var current = minD;
		while (current.getTime() <= maxD.getTime()) {
			result.push(current);
			switch (unit) {
				case hour:
					current = DateTools.addHours(current, count);
				case day:
					current = DateTools.addDays(current, count);
				case month:
					current = DateTools.addMonths(current, count);
				case year:
					current = DateTools.addYears(current, count);
			}
		}
		// Include the first equidistant tick that reaches or passes max, so the
		// axis always covers the full data range.
		if (result[result.length - 1].getTime() < maxD.getTime()) {
			result.push(current);
		}
		return result;
	}

	public function setLabels(values:Array<String>):Void {
		if (ticks == null) {
			labels = values;
			return;
		}
		labels = ticks.map(tick -> std.DateTools.format(tick, format));
	}
}
