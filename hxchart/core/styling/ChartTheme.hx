package hxchart.core.styling;

/**
 * Central display colors shared by every hxchart backend: axis lines,
 * gridlines, text, bar tracks and the tooltip/legend panels used to be
 * hardcoded per component; they now resolve from here, so a host can
 * re-theme every chart in one place. Hosts set the fields before building
 * charts (e.g. `ChartTheme.axisColor = 0xCCCCCC;` for a dark host).
 */
class ChartTheme {
	/** Axis line and tick color. */
	public static var axisColor:Int = 0x000000;
	/** Gridline color drawn across the plot area. */
	public static var gridColor:Int = 0xDDDDDD;
	/** Background track behind a vote bar, spanning the full bar axis. */
	public static var trackColor:Int = 0xF2F2F2;
	/** Default text color for axis/tick/legend/tooltip labels. */
	public static var textColor:Int = 0x000000;
	/** Tooltip and legend panel background. */
	public static var panelBackground:Int = 0xf5f5f5;
	/** Tooltip and legend panel border. */
	public static var panelBorder:Int = 0x000000;
	/** Legend node color while its group is toggled off. */
	public static var dimmedColor:Int = 0xAAAAAA;
}
