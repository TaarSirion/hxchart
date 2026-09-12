package hxchart.core.interaction;

/**
 * Pure zoom-domain math for axis interactions.
 */
class ZoomTools {
	/**
	 * Scales a domain around an anchor value by `factor` (> 1 zooms out,
	 * < 1 zooms in). The anchor keeps its relative position inside the domain.
	 */
	public static function newDomain(min:Float, max:Float, anchor:Float, factor:Float):{min:Float, max:Float} {
		return {
			min: anchor - (anchor - min) * factor,
			max: anchor + (max - anchor) * factor
		};
	}

	/**
	 * Shifts a domain by `offset` value units (panning).
	 */
	public static function panDomain(min:Float, max:Float, offset:Float):{min:Float, max:Float} {
		return {min: min + offset, max: max + offset};
	}

	/**
	 * Clamps a zoomed domain (rules 1 + 2):
	 * - the domain extends at most `overshoot` (a fraction of the original
	 *   span) beyond the original domain, so the view can go slightly past
	 *   the default positioning; with `overshoot = 0` the original domain is
	 *   the hard zoom-out floor,
	 * - the span never shrinks below `minSpan` (numeric degeneration guard);
	 *   when it would, the span is raised to `minSpan` around the domain
	 *   midpoint.
	 */
	public static function clampZoom(min:Float, max:Float, origMin:Float, origMax:Float, minSpan:Float, overshoot:Float = 0):{min:Float, max:Float} {
		final boundSpan = (origMax - origMin) * overshoot;
		final low = origMin - boundSpan;
		final high = origMax + boundSpan;
		// The zoom-in floor is enforced by the caller (it knows the scroll
		// direction); here a post-clamp span below the minimum is raised back
		// to it around the midpoint.
		if (min < low && max > high) {
			// Zoomed out past the bound on both sides: the default view (plus
			// overshoot) is the floor.
			min = low;
			max = high;
		} else {
			if (min < low) {
				min = low;
			}
			if (max > high) {
				max = high;
			}
		}
		if (max - min < minSpan) {
			final anchor = (max + min) / 2;
			min = anchor - minSpan / 2;
			max = anchor + minSpan / 2;
			if (min < low) {
				max += low - min;
				min = low;
			}
			if (max > high) {
				min -= max - high;
				max = high;
			}
		}
		return {min: min, max: max};
	}

	/**
	 * Clamps a panned domain (rule 3): the span is preserved and the window is
	 * shifted back inside the original domain widened by `overshoot` (a
	 * fraction of the original span), so the data can only be dragged slightly
	 * past the default view. Requires span <= original span (guaranteed by
	 * rule 1).
	 */
	public static function clampPan(min:Float, max:Float, origMin:Float, origMax:Float, overshoot:Float = 0):{min:Float, max:Float} {
		final boundSpan = (origMax - origMin) * overshoot;
		final low = origMin - boundSpan;
		final high = origMax + boundSpan;
		final span = max - min;
		if (min < low) {
			min = low;
			max = low + span;
		}
		if (max > high) {
			max = high;
			min = high - span;
		}
		if (min < low) {
			min = low;
		}
		return {min: min, max: max};
	}
}