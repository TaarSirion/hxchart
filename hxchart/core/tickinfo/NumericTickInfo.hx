package hxchart.core.tickinfo;

import hxchart.core.utils.ArrayTools;
import hxchart.core.utils.CompassOrientation;
import haxe.ds.Vector;
import hxchart.core.utils.Utils;

class NumericTickInfo implements TickInfo {
	public var tickNum:Int;
	public var tickDist:Float;
	public var zeroIndex:Int;
	public var labels:Array<String>;
	public var useSubTicks:Bool;
	public var subTickNum:Int;
	public var subLabels:Array<String>;
	public var subTicksPerPart:Int;
	public var labelPosition:CompassOrientation;

	/**
	 * Determines the number of decimal places the tick label shows.
	 */
	public var precision(default, set):Int;

	function set_precision(precision:Int) {
		return this.precision = precision;
	}

	/**
	 * Determines the step size between ticks. Based on a base-10 exponent.
	 */
	public var power(default, set):Float;

	/**
	 * The value step between consecutive ticks. Sticky state: pans keep it,
	 * only a span change (zoom) recomputes it.
	 */
	public var step:Float = 0;

	function set_power(power:Float) {
		return this.power = power;
	}

	/**
	 * Negative Number of Ticks
	 */
	public var negNum(default, set):Int;

	function set_negNum(num:Int) {
		return negNum = num;
	}

	/**
	 * Min tick value.
	 */
	public var min(default, set):Float;

	function set_min(min:Float) {
		return this.min = min;
	}

	/**
	 * Max tick value.
	 */
	public var max(default, set):Float;

	function set_max(max:Float) {
		return this.max = max;
	}

	/**
	 * Negative Number of subticks.
	 */
	public var subNegNum(default, set):Int;

	function set_subNegNum(num:Int) {
		return subNegNum = num;
	}

	/**
	 * Remove leading numbers from the subtick labels.
	 */
	public var removeLead(default, set):Bool;

	function set_removeLead(remove:Bool) {
		return removeLead = remove;
	}

	/**
	 * Create a new object of NumericTickInfo.
	 * @param min Min value of the axis.
	 * @param max Max value of the axis.
	 */
	public function new(values:Map<String, Array<Float>>, useSubTicks:Bool = false, subTicksPerPart:Int = 3, removeLead:Bool = false) {
		if (values.exists("min")) {
			this.min = values.get("min")[0];
		}
		if (values.exists("max")) {
			this.max = values.get("max")[0];
		}
		if (values.exists("ticks")) {
			var ticks:Array<Float> = values.get("ticks");
			ticks = ArrayTools.unique(ticks);
			ticks.sort(Reflect.compare);
			tickNum = ticks.length;
			negNum = ticks.filter(tick -> tick < 0).length;
			labels = ticks.map(tick -> Std.string(tick));
			zeroIndex = ticks.indexOf(0);
			if (zeroIndex == -1) {
				zeroIndex = negNum;
				tickNum++;
				labels.insert(zeroIndex, "0");
			}
			return;
		}
		this.useSubTicks = useSubTicks;
		this.subTicksPerPart = subTicksPerPart;
		this.removeLead = removeLead;
		calcPower();
		calcTickNum();
		setLabels([]);
	}

	function calcPower() {
		var pow = 1;
		if (max > 1) {
			pow = Math.floor(Math.log(max - 1) / Math.log(10));
		} else if (max > 0 && max <= 1) {
			pow = Math.floor(Math.log(max) / Math.log(10));
		} else if (max <= 0 && min >= -1) {
			pow = Math.floor(Math.log(Math.abs(min)) / Math.log(10));
		} else if (max <= 0 && min < -1) {
			pow = Math.floor(Math.log(Math.abs(min) - 1) / Math.log(10));
		}
		power = Math.pow(10, pow);
		var diff = Math.abs(max) + Math.abs(min);
		// In case the current calculation is not able to envelope all values in 16 ticks, we need to do a different calculation.
		if (Math.floor(diff / power) > 16) {
			var rawStep = diff / 16;
			var step:Float = Math.floor(rawStep);
			if (rawStep < 1) {
				step = rawStep;
			}
			pow = Math.floor(Math.log(step) / Math.log(10));
			power = Math.pow(10, pow);
			if (power >= step) {
				step = power;
			} else if (power * 2 >= step) {
				step = power * 2;
			} else if (power * 5 >= step) {
				step = power * 5;
			} else {
				step = power * 10;
			}
			power = step;
		}
		precision = power < 1 ? -1 * pow : pow;
	}

	/**
	 * Calculate the number of ticks.
	 * Will add an extra tick for 0.
	 */
	/**
	 * Tick info for an arbitrary domain (zoom/pan): generates nice-step ticks
	 * covering the whole domain. Unlike the min/max constructor path this does
	 * not force the range to start at zero and does not insert a phantom zero
	 * tick when the domain excludes it — both would break zoomed domains.
	 */
	public static function forDomain(min:Float, max:Float, event:DomainEvent, ?previous:NumericTickInfo):NumericTickInfo {
		final span = max - min;
		if (!Math.isFinite(span) || span <= 0) {
			return new NumericTickInfo(["min" => [min], "max" => [max]]);
		}
		// The tick step is sticky state carried by the tick info: a PAN keeps
		// the step of the tick info it pans (only the tick VALUES are
		// recalculated from the new min/max), a ZOOM recomputes it from the new
		// span. Subtick configuration follows the same rule.
		var step:Float = 0;
		var useSubTicks = false;
		var subTickNum = 0;
		var pan = false;
		if (event == DomainEvent.PanDomain && previous != null && previous.tickNum > 1 && previous.max > previous.min) {
			// The original min/max-constructor tick infos never set `step`
			// (it defaults to 0): the sticky step is derived from their evenly
			// spaced labels, so the pan keeps the step as it was created.
			step = previous.step > 0 ? previous.step : (previous.max - previous.min) / (previous.tickNum - 1);
			useSubTicks = previous.useSubTicks;
			subTickNum = previous.subTickNum;
			pan = true;
		}
		if (step <= 0 || !Math.isFinite(step)) {
			// Zoom, or a pan whose tick info carries no usable step: derive the
			// step from the span. (A zero step would also make the grid loop
			// below spin forever, so it must never survive to the loop.)
			final roughStep = span / 4;
			final pow = Math.floor(Math.log(roughStep) / Math.log(10));
			step = Math.pow(10, pow);
			if (step * 5 <= roughStep) {
				step = step * 5;
			} else if (step * 2 <= roughStep) {
				step = step * 2;
			}
		}
		// All labels are formatted with a span-derived precision: raw float
		// edges (0.260869565217391131...) would flicker with every zoom step.
		final labelPrec = Math.max(0, Math.ceil(-Math.log(span) / Math.log(10)) + 1);
		// Only the nice grid points strictly inside the domain become ticks:
		// the domain edges move continuously while panning, and edge ticks
		// would change their spacing on every drag frame. The coordinate
		// functions extrapolate from the interior ticks to the domain edges.
		final values:Array<Float> = [];
		var zeroIndex = -1;
		var negNum = 0;
		// The loop iterates a bounded count derived from the span: it cannot
		// spin even if a pathological step slips through.
		final gridCount = Math.ceil(span / step) + 2;
		var t = Math.floor(min / step) * step;
		var i = 0;
		while (i < gridCount && t <= max + step * 0.001) {
			if (t > min + step * 0.001 && t < max - step * 0.001) {
				final rounded = Math.round(t * Math.pow(10, labelPrec)) / Math.pow(10, labelPrec);
				values.push(rounded);
				if (rounded == 0) {
					zeroIndex = values.length - 1;
				}
				if (rounded < 0) {
					negNum++;
				}
			}
			t += step;
			i++;
		}
		if (values.length == 0) {
			// Degenerate: no grid point inside the domain falls back to the
			// domain edges.
			values.push(min);
			values.push(max);
		}
		final tickInfo = new NumericTickInfo(["ticks" => values]);
		// The ticks constructor inserts a phantom zero tick and adjusts the
		// tick count; a zoomed domain must keep exactly the generated ticks.
		tickInfo.tickNum = values.length;
		// Every label is formatted at the span precision, the degenerate
		// fallback included: raw float domain edges (1.9999999999999998) must
		// never surface as tick labels.
		tickInfo.labels = [for (v in values) Std.string(Math.round(v * Math.pow(10, labelPrec)) / Math.pow(10, labelPrec))];
		tickInfo.zeroIndex = zeroIndex;
		tickInfo.min = min;
		tickInfo.max = max;
		tickInfo.step = step;
		tickInfo.useSubTicks = useSubTicks;
		tickInfo.subTickNum = subTickNum;
		return tickInfo;
	}

	public function calcTickNum() {
		var maxRound = max < 0 ? 0 : Utils.roundToPrec(max, precision);
		var minRound = min < 0 ? Utils.roundToPrec(min, precision) : 0;
		max = maxRound;
		min = minRound;
		var dist = Math.abs(minRound) + maxRound;
		tickNum = Math.round(dist / power);
		// Add extra tickNum for 0
		tickNum++;
		subTickNum = 0;
		if (useSubTicks) {
			var tickSpaces = tickNum - 1;
			subTickNum = tickSpaces * subTicksPerPart;
		}
		var ratio = calcRatio(dist);
		calcZeroIndex(ratio);
		calcNegNum();
	}

	/**
	 * Calculate the positive ratio of an axis.
	 * Will result in **0** if max is **0**.
	 * In **1** if min is **0**.
	 * And in **max / dist** else.
	 * @param dist Distance between rounded min and max values.
	 */
	private function calcRatio(dist:Float):Float {
		if (max == 0) {
			return 0;
		} else if (min == 0) {
			return 1;
		}
		return max / dist;
	}

	/**
	 * Calculate the index of the zero tick.
	 * Will result in **0** for a ratio of 1.
	 * In **1** for a ratio of **0**.
	 * And in **round(tickNum * (1 - ratio))** else.
	 * @param ratio Ratio of positive ticks.
	 */
	private function calcZeroIndex(ratio:Float) {
		if (ratio == 1) {
			zeroIndex = 0;
		} else if (ratio == 0) {
			zeroIndex = tickNum - 1;
		} else {
			zeroIndex = Math.round((tickNum - 1) * (1 - ratio));
		}
	}

	/**
	 * Calculate the number of negative ticks.
	 * Inverts the zeroIndex and subtracts it from tickNum.
	 */
	private function calcNegNum() {
		negNum = zeroIndex > 0 ? zeroIndex : 0;
		subNegNum = 0;
		if (useSubTicks) {
			subNegNum = negNum * subTicksPerPart;
		}
	}

	/**
	 * Set the labels of the ticks.
	 * @param values Not used in this implementation, because NumericTickInfo calculates the labels itself.
	 */
	public function setLabels(values:Array<String>) {
		labels = new Vector(tickNum).toArray();
		var betweenTickStep = 0.0;
		var subTickPrec = 0;
		var roundPrec = 0;
		if (useSubTicks) {
			subLabels = new Vector(subTickNum).toArray();
			var vv = power / (subTicksPerPart + 1);
			subTickPrec = precision + 2;
			roundPrec = vv < 1 && vv > -1 ? precision + 2 : -1 * precision;
			betweenTickStep = Utils.roundToPrec(vv, roundPrec);
		}
		var subIndex = 0;
		for (i in 0...negNum) {
			var negTick = negNum - i;
			var negValue = -1 * power * negTick;
			labels[i] = "" + Utils.floatToStringPrecision(negValue, precision);
			if (useSubTicks) {
				var loopValue = negValue;
				for (j in 0...subTicksPerPart) {
					loopValue += betweenTickStep;
					var subLabel = "" + Utils.floatToStringPrecision(loopValue, subTickPrec);
					if (removeLead) {
						subLabels[subIndex] = "." + Utils.removeLeadingNumbers(subLabel);
					} else {
						subLabels[subIndex] = subLabel;
					}
					subIndex++;
				}
			}
		}
		labels[zeroIndex] = "0";
		for (i in (zeroIndex + 1)...tickNum) {
			var value = power * (i - zeroIndex);
			labels[i] = "" + Utils.floatToStringPrecision(value, precision);
			if (useSubTicks) {
				var loopValue = power * (i - zeroIndex - 1);
				for (j in 0...subTicksPerPart) {
					loopValue += betweenTickStep;
					var subLabel = "" + Utils.floatToStringPrecision(loopValue, subTickPrec);
					if (removeLead) {
						subLabels[subIndex] = "." + Utils.removeLeadingNumbers(subLabel);
					} else {
						subLabels[subIndex] = subLabel;
					}
					subIndex++;
				}
			}
		}
	}
}
