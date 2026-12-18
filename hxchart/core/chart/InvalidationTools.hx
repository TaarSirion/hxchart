package hxchart.core.chart;

import hxchart.core.chart.Invalidation;

/**
 * Maps invalidation flags to the pipeline stages that must re-run. The stage
 * mapping lives in the core so backends stay thin and the behavior is testable
 * headless.
 */
class InvalidationTools {
	/** `setData` re-runs when data or style changed (styling is baked into the data records). */
	public static function needsData(flags:Invalidation):Bool {
		return flags.data || flags.style;
	}

	/** `positionData` re-runs when data or the axis domain changed. */
	public static function needsPosition(flags:Invalidation):Bool {
		return flags.data || flags.axes;
	}

	/** Rendering re-runs on any change. */
	public static function needsRender(flags:Invalidation):Bool {
		return flags.any();
	}
}