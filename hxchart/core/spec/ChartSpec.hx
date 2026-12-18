package hxchart.core.spec;

/**
 * Declarative definition of a chart — the public API for defining charts. All
 * defaults (axes, styling, groups, palette) are filled by `SpecTools.normalize`,
 * which turns the spec into the internal compile target (`NormalizedChart`).
 *
 * The spec is plain data: it can be built and stored, which is what spec
 * diffing relies on. Trail `events` callbacks are functions, so a spec that
 * uses them is not JSON-serializable.
 * @param trails One entry per trail of the chart.
 * @param axes Optional. Declared axes, referenced by trails through
 *   `TrailSpec.axisIds`. When absent, a shared axis pair `"x"` (rotation 0)
 *   and `"y"` (rotation 90) is used, with axis types inferred from the data.
 * @param layout Optional. Layout options (legend, title).
 * @param interactions Optional. Interaction behaviors; defaults to `[Tooltip]`.
 */
@:structInit class ChartSpec<Tx, Ty> {
	public var trails:Array<TrailSpec<Tx, Ty>>;
	@:optional public var axes:Array<AxisSpec>;
	@:optional public var layout:LayoutSpec;
	@:optional public var interactions:Array<InteractionSpec>;
}
