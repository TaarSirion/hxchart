package hxchart.core.coordinates;

import hxchart.core.utils.Point;
import hxchart.core.tick.Tick;

class TrailCalcs {
	/**
	 * Transforms a numerical value from a source range [min, max] to a target range [tickLow, tickHigh].
	 * This is essentially a linear interpolation. 
	 * Mostly used for interpolating a value from its original range to its coordinate position on one axis.
	 *
	 * @param tickLow The lower bound of the target range.
	 * @param tickHigh The upper bound of the target range.
	 * @param value The numerical value to transform.
	 * @param min The lower bound of the source range.
	 * @param max The upper bound of the source range.
	 * @return The transformed value in the target range.
	 */
	public static function transformValueBetweenTicks(tickLow:Float, tickHigh:Float, value:Float, min:Float, max:Float) {
		return tickLow + (tickHigh - tickLow) * (value - min) / (max - min);
	}

	/**
	 * Calculates the coordinate for a bar in a bar chart.
	 * The value is bracketed between its two neighboring ticks and interpolated,
	 * so bars on either side of the zero tick (mixed positive/negative values)
	 * resolve correctly. Values beyond the first/last tick are extrapolated,
	 * which stacked accumulations can require.
	 *
	 * @param ticks An array of `Tick` objects representing the axis ticks.
	 * @param value The numerical value for which to calculate the bar coordinate.
	 * @param useY A boolean indicating whether to calculate for the Y-axis (true) or X-axis (false).
	 * @return The calculated coordinate (either X or Y) for the bar.
	 */
	public static function calcBarCoordinates(ticks:Array<Tick>, value:Float, useY:Bool) {
		var highIndex = -1;
		for (i => tick in ticks) {
			if (Std.parseFloat(tick.text) >= value) {
				highIndex = i;
				break;
			}
		}
		var lowIndex = highIndex - 1;
		if (highIndex == -1) {
			// Beyond the last tick (stacked sums can exceed the axis range):
			// extrapolate from the last two ticks.
			highIndex = ticks.length - 1;
			lowIndex = highIndex - 1;
		} else if (highIndex == 0) {
			// Below the first tick: extrapolate from the first two.
			highIndex = lowIndex + 1 <= ticks.length - 1 ? lowIndex + 1 : 0;
			lowIndex = 0;
		}
		final high = Std.parseFloat(ticks[highIndex].text);
		final low = Std.parseFloat(ticks[lowIndex].text);
		final posHigh = useY ? ticks[highIndex].middlePos.y : ticks[highIndex].middlePos.x;
		final posLow = useY ? ticks[lowIndex].middlePos.y : ticks[lowIndex].middlePos.x;
		if (high == low) {
			return posHigh;
		}
		return transformValueBetweenTicks(posLow, posHigh, value, low, high);
	}

	/**
	 * Calculates the coordinate for a point in a scatter plot.
	 * It determines the position by interpolating the value between the two nearest ticks
	 * that bracket the given value.
	 *
	 * @param ticks An array of `Tick` objects representing the axis ticks.
	 * @param value The numerical value for which to calculate the scatter plot coordinate.
	 * @param useY A boolean indicating whether to calculate for the Y-axis (true) or X-axis (false).
	 * @return The calculated coordinate (either X or Y) for the scatter plot point.
	 */
	public static function calcScatterCoordinates(ticks:Array<Tick>, value:Float, useY:Bool) {
		var largerTicks = ticks.filter(tick -> Std.parseFloat(tick.text) >= value);
		var max = Std.parseFloat(largerTicks[0].text);
		var maxIndex = ticks.indexOf(largerTicks[0]);
		var minIndex = maxIndex == 0 ? 0 : maxIndex - 1;
		var min = Std.parseFloat(ticks[minIndex].text);
		if (max == min) {
			return useY ? ticks[minIndex].middlePos.y : ticks[minIndex].middlePos.x;
		}
		var tickLow = useY ? ticks[minIndex].middlePos.y : ticks[minIndex].middlePos.x;
		var tickHigh = useY ? largerTicks[0].middlePos.y : largerTicks[0].middlePos.x;
		return transformValueBetweenTicks(tickLow, tickHigh, value, min, max);
	}

	/**
	 * Calculates the coordinate for a point on a date axis.
	 * It determines the position by interpolating the value between the two nearest ticks
	 * that bracket the given date, using the tick timestamps (`tick.num`).
	 *
	 * @param ticks An array of `Tick` objects representing the axis ticks.
	 * @param value The date value for which to calculate the coordinate.
	 * @param useY A boolean indicating whether to calculate for the Y-axis (true) or X-axis (false).
	 * @return The calculated coordinate (either X or Y).
	 */
	public static function calcDateScatterCoordinates(ticks:Array<Tick>, value:Date, useY:Bool) {
		var v = value.getTime();
		var largerTicks = ticks.filter(tick -> tick.num >= v);
		var max = largerTicks[0].num;
		var maxIndex = ticks.indexOf(largerTicks[0]);
		var minIndex = maxIndex == 0 ? 0 : maxIndex - 1;
		var min = ticks[minIndex].num;
		if (max == min) {
			return useY ? ticks[minIndex].middlePos.y : ticks[minIndex].middlePos.x;
		}
		var tickLow = useY ? ticks[minIndex].middlePos.y : ticks[minIndex].middlePos.x;
		var tickHigh = useY ? largerTicks[0].middlePos.y : largerTicks[0].middlePos.x;
		return transformValueBetweenTicks(tickLow, tickHigh, v, min, max);
	}

	/**
	 * Retrieves the middle position of a tick that corresponds to a given categoric value.
	 *
	 * @param value The string representation of the categoric value to find.
	 * @param ticks An array of `Tick` objects representing the axis ticks.
	 * @return A `Point` object representing the middle position (x, y) of the matching tick,
	 *         or `null` if no tick matches the given value.
	 */
	public static function getCategoricPosFromTick(value:String, ticks:Array<Tick>):Point {
		var ticksFiltered = ticks.filter(x -> {
			return x.text == value;
		});
		if (ticksFiltered == null || ticksFiltered.length == 0) {
			return null;
		}
		return ticksFiltered[0].middlePos;
	}
}
