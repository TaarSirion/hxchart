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
		if (ticks.length == 0) {
			return Math.NaN;
		}
		// The domain maps linearly onto the tick span, so values outside the
		// axis range (stacked sums, zero outside a zoomed domain) extrapolate
		// naturally instead of clamping.
		final vFirst = Std.parseFloat(ticks[0].text);
		final vLast = Std.parseFloat(ticks[ticks.length - 1].text);
		final posFirst = useY ? ticks[0].middlePos.y : ticks[0].middlePos.x;
		final posLast = useY ? ticks[ticks.length - 1].middlePos.y : ticks[ticks.length - 1].middlePos.x;
		if (vLast == vFirst) {
			return posFirst;
		}
		return posFirst + (value - vFirst) / (vLast - vFirst) * (posLast - posFirst);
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
		if (ticks.length == 0) {
			return null;
		}
		// The domain maps linearly onto the tick span (value-based tick
		// positioning), so the position of a value interpolates between the
		// first and last tick. Values outside the axis range (zoom/pan can move
		// the domain away from the data) EXTRAPOLATE: the caller decides
		// visibility (scatter points hide, line polylines clip at the plot
		// rect).
		final vFirst = Std.parseFloat(ticks[0].text);
		final vLast = Std.parseFloat(ticks[ticks.length - 1].text);
		final posFirst = useY ? ticks[0].middlePos.y : ticks[0].middlePos.x;
		final posLast = useY ? ticks[ticks.length - 1].middlePos.y : ticks[ticks.length - 1].middlePos.x;
		if (vLast == vFirst) {
			return posFirst;
		}
		return posFirst + (value - vFirst) / (vLast - vFirst) * (posLast - posFirst);
	}

	public static function calcDateScatterCoordinates(ticks:Array<Tick>, value:Date, useY:Bool) {
		var v = value.getTime();
		if (ticks.length == 0) {
			return null;
		}
		// Values outside the tick span (zoom/pan can move the domain away from
		// the data) EXTRAPOLATE from the edge pair of ticks, mirroring the
		// numeric path: the trail keeps a real coordinate (possibly beyond the
		// plot) and the caller decides visibility (scatter hides via
		// `isOffPlot`, line polylines clip at the plot rect). Returning null
		// here would leave `dataPoint.coord` stale and pull polyline ends to
		// (0,0) when zoomed in.
		var lowerIndex = 0;
		var upperIndex = ticks.length - 1;
		for (i in 0...ticks.length - 1) {
			if (ticks[i].num <= v && v <= ticks[i + 1].num) {
				lowerIndex = i;
				upperIndex = i + 1;
				break;
			}
		}
		final min = ticks[lowerIndex].num;
		final max = ticks[upperIndex].num;
		if (max == min) {
			return useY ? ticks[upperIndex].middlePos.y : ticks[upperIndex].middlePos.x;
		}
		final tickLow = useY ? ticks[lowerIndex].middlePos.y : ticks[lowerIndex].middlePos.x;
		final tickHigh = useY ? ticks[upperIndex].middlePos.y : ticks[upperIndex].middlePos.x;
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
	/**
	 * Clips the segment (ax, ay) - (bx, by) against the rectangle
	 * `[xMin, xMax] x [yMin, yMax]` (Liang-Barsky). Returns the clipped
	 * endpoints, or null when the segment lies entirely outside.
	 */
	public static function clipSegmentToRect(ax:Float, ay:Float, bx:Float, by:Float, xMin:Float, xMax:Float, yMin:Float,
			yMax:Float):Null<{ax:Float, ay:Float, bx:Float, by:Float}> {
		var t0 = 0.0;
		var t1 = 1.0;
		final dx = bx - ax;
		final dy = by - ay;
		final edges = [
			{p: -dx, q: ax - xMin}, // left
			{p: dx, q: xMax - ax}, // right
			{p: -dy, q: ay - yMin}, // bottom
			{p: dy, q: yMax - ay} // top
		];
		for (edge in edges) {
			if (edge.p == 0) {
				if (edge.q < 0) {
					return null; // parallel and outside
				}
				continue;
			}
			final t = edge.q / edge.p;
			if (edge.p < 0) {
				if (t > t1) {
					return null;
				}
				if (t > t0) {
					t0 = t;
				}
			} else {
				if (t < t0) {
					return null;
				}
				if (t < t1) {
					t1 = t;
				}
			}
		}
		return {
			ax: ax + t0 * dx,
			ay: ay + t0 * dy,
			bx: ax + t1 * dx,
			by: ay + t1 * dy
		};
	}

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
