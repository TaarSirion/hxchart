package hxchart.core.spec;

/**
 * Declarative interaction behaviors of a `ChartSpec`. Phase 1 stores and
 * validates them; later phases attach behavior.
 */
enum InteractionSpec {
	/** Default when `interactions` is absent. */
	Tooltip;
	/** Axes that may be zoomed; `Zoom(null)` zooms all axes. */
	Zoom(axes:Null<Array<String>>);
	Brush;
	LegendToggle;
}