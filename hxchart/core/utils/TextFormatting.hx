package hxchart.core.utils;

/**
 * Helpers for tick-label text: percent shares and number detection.
 */
class TextFormatting {
	/**
	 * Text of a percent-formatted tick label: one decimal with a trailing `.0`
	 * trimmed, e.g. `38.5 %` or `40 %`.
	 */
	public static function formatPercentLabel(value:Float, total:Float):String {
		var share = total == 0 ? 0 : value / total * 100;
		if (!Math.isFinite(share)) {
			share = 0;
		}
		var rounded = Math.round(share * 10) / 10;
		if (rounded == 0) {
			rounded = 0; // avoid a "-0" label for tiny negative shares
		}
		var text = Std.string(rounded);
		// `Std.string` already drops an exact `.0` on the common targets; trim
		// defensively for targets that render it explicitly.
		if (StringTools.endsWith(text, ".0")) {
			text = text.substr(0, text.length - 2);
		}
		return text + " %";
	}

	/**
	 * Whether `text` is a plain decimal number and nothing else. `parseFloat`
	 * alone would accept a numeric prefix (`"2025-01-01"`, `"5x"`), which must
	 * stay verbatim on a value axis.
	 */
	public static function isPlainNumber(text:String):Bool {
		if (text == null || text.length == 0) {
			return false;
		}
		final value = Std.parseFloat(text);
		return Math.isFinite(value) && Std.string(value) == text;
	}
}
