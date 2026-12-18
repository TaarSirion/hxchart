package hxchart.core.tickinfo;

/**
 * Tick info with a fixed, verbatim label list.
 *
 * Unlike `StringTickInfo` it does not deduplicate labels and does not prepend
 * an empty slot, so repeated labels (`["", "4", "4"]`) and an explicit leading
 * slot stay exactly as given. That is what a value axis needs: one label per
 * category, in the category axis' row order.
 *
 * The `Axis` positions the ticks like `StringTickInfo`'s: it applies the same
 * centering increment for both, so a fixed list and a string list with the
 * same label count land on the same rows.
 */
class FixedTickInfo implements TickInfo {
	public var tickNum:Int;
	public var tickDist:Float = 0;
	public var zeroIndex:Int;
	public var labels:Array<String>;
	public var useSubTicks:Bool = false;
	public var subTickNum:Int = 0;
	public var subLabels:Array<String> = [];
	public var subTicksPerPart:Int = 0;

	/**
	 * @param labels Labels in tick order, used verbatim.
	 */
	public function new(labels:Array<String>) {
		this.labels = labels == null ? [] : labels.copy();
		zeroIndex = 0;
		calcTickNum();
	}

	public function calcTickNum():Void {
		tickNum = labels.length;
	}

	/**
	 * Replaces the label list verbatim: no deduplication, no leading slot.
	 */
	public function setLabels(values:Array<String>):Void {
		labels = values == null ? [] : values.copy();
		calcTickNum();
	}
}
