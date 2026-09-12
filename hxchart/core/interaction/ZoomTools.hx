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
	 * - the domain never extends beyond the original domain (the default view
	 *   is the zoom-out floor),
	 * - the span never shrinks below `minSpan` (numeric degeneration guard);
	 *   when it would, the span is raised to `minSpan` around the domain
	 *   midpoint.
	 */
	public static function clampZoom(min:Float, max:Float, origMin:Float, origMax:Float, minSpan:Float):{min:Float, max:Float} {
		// The zoom-in floor is enforced by the caller (it knows the scroll
		// direction); here a post-clamp span below the minimum is raised back
		// to it around the midpoint.
		if (min < origMin && max > origMax) {
			// Zoomed out past the original domain on both sides: the default
			// view is the floor.
			min = origMin;
			max = origMax;
		} else {
			if (min < origMin) {
				min = origMin;
			}
			if (max > origMax) {
				max = origMax;
			}
		}
		if (max - min < minSpan) {
			final anchor = (max + min) / 2;
			min = anchor - minSpan / 2;
			max = anchor + minSpan / 2;
			if (min < origMin) {
				max += origMin - min;
				min = origMin;
			}
			if (max > origMax) {
				min -= max - origMax;
				max = origMax;
			}
		}
		return {min: min, max: max};
	}

	/**
	 * Clamps a panned domain (rule 3): the span is preserved and the window is
	 * shifted back inside the original domain, so the data can never be dragged
	 * out of view. Requires span <= original span (guaranteed by rule 1).
	 */
	public static function clampPan(min:Float, max:Float, origMin:Float, origMax:Float):{min:Float, max:Float} {
		final span = max - min;
		if (min < origMin) {
			min = origMin;
			max = origMin + span;
		}
		if (max > origMax) {
			max = origMax;
			min = origMax - span;
		}
		if (min < origMin) {
			min = origMin;
		}
		return {min: min, max: max};
	}
}