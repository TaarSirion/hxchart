package hxchart.core.spec;

/**
 * Declarative interaction behaviors of a `ChartSpec`.
 *
 * Tooltip, Zoom and LegendToggle are implemented by the HaxeUI and HTML
 * backends. Brush is reserved for future selection support; current backends
 * ignore it.
 */
enum InteractionSpec {
	/** Default when `interactions` is absent. */
	Tooltip;
	/** Axes that may be zoomed; `Zoom(null)` zooms all axes. */
	Zoom(axes:Null<Array<String>>);
	Brush;
	LegendToggle;
}