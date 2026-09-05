package hxchart.core.chart;

/**
 * Layers of a chart that can change independently. Marking exactly the layers
 * that changed lets the update pass re-run only the affected stages:
 * - `Data`: trace data content changed -> data + positioning + render.
 * - `Style`: trace style changed -> data (colors/alpha are baked in) + render.
 * - `Axes`: axis domain changed (e.g. zoom) -> positioning + render.
 * - `Layout`: chart/canvas size changed -> render only.
 * - `Legend`: legend entries changed -> legend rebuild.
 */
enum InvalidationFlag {
	Data;
	Style;
	Axes;
	Layout;
	Legend;
}