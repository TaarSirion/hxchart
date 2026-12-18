package hxchart.core.trails;

import haxe.Exception;
import hxchart.core.axis.Axis;
import hxchart.core.axis.AxisInfo;
import hxchart.core.axis.AxisLayer;
import hxchart.core.coordinates.CoordinateSystem;
import hxchart.core.coordinates.TrailCalcs;
import hxchart.core.data.DataLayer;
import hxchart.core.data.DataLayer.TrailData;
import hxchart.core.data.ValueAccess.ValueAccess;
import hxchart.core.data.ValueAccess.ValueAccessFactory;
import hxchart.core.interaction.HitTester;
import hxchart.core.interaction.PickResult;
import hxchart.core.styling.StyleValue;
import hxchart.core.styling.TrailStyle;
import hxchart.core.styling.VoteBarSpan;
import hxchart.core.tickinfo.NumericTickInfo;
import hxchart.core.utils.Point;

/**
 * One category of a vote bar: its label, the combined value of every row that
 * carries that label, and the first row's values as the representative values.
 */
typedef VoteBarCategory<Tx, Ty> = {
	label:String,
	sum:Float,
	x:Tx,
	y:Ty
}

/**
 * A vote bar's data folded per category, in order of first appearance.
 *
 * `total` is the combined value of all categories, `largest` the biggest
 * category sum; `VoteBarSpan` decides which of the two the value axis spans.
 */
typedef VoteBarAggregate<Tx, Ty> = {
	categories:Array<VoteBarCategory<Tx, Ty>>,
	total:Float,
	largest:Float
}

/**
 * Drawing state of one category bar. `coord` is the bar's lower-right corner in
 * core space, `width` extends toward the zero line, `trackStart` is the track's
 * left edge, `trackWidth` spans the full bar axis and `height` is the bar's
 * thickness.
 */
typedef VoteBarDataRec<Tx, Ty> = {
	coord:Point,
	width:Float,
	trackStart:Float,
	trackWidth:Float,
	height:Float,
	values:{x:Tx, y:Ty},
	sum:Float,
	label:String,
	groupIndex:Int,
	color:Int,
	alpha:Float,
	borderAlpha:Float,
	borderColor:Int,
	borderWidth:Float
}

/**
 * Horizontal bar trail with one bar per category, where a bar's length is its
 * category's share of the combined value.
 *
 * The data is (value, category) pairs; duplicate category labels are summed
 * before drawing. A vote bar needs a linear x axis (the values) and a
 * categorical y axis (the categories).
 */
class VoteBar<Tx, Ty> implements AxisLayer implements DataLayer<Tx, Ty> implements HitTester<Tx, Ty> {
	/** Thickness of a bar as a share of its category slot, matching `Bar`. */
	public static inline final SLOT_THICKNESS_SHARE:Float = 2 / 3;

	static inline final DEFAULT_BORDER_COLOR:Int = 0x000000;
	static inline final DEFAULT_BORDER_WIDTH:Float = 1;

	public var coordSystem:CoordinateSystem;

	public var axes:Axis;

	public var trailInfo:TrailInfo<Tx, Ty>;

	/** One record per category, in the aggregate's first-appearance order. */
	public var data:Array<VoteBarDataRec<Tx, Ty>> = [];

	var xAccess:ValueAccess<Tx>;

	public function new(trailInfo:TrailInfo<Tx, Ty>, axes:Axis, coordSystem:CoordinateSystem) {
		if (trailInfo.axisInfo[0].type != linear || trailInfo.axisInfo[1].type != categorical) {
			throw new Exception("A vote bar needs a 'linear' x axis and a 'categorical' y axis.");
		}

		xAccess = ValueAccessFactory.fromAxisType(trailInfo.axisInfo[0].type);

		this.coordSystem = coordSystem;

		if (axes != null) {
			this.axes = axes;
		}
		this.trailInfo = trailInfo;
	}

	/**
	 * Folds (value, category) rows per category: labels keep their order of
	 * first appearance, duplicate labels are summed.
	 *
	 * Throws when x and y are not paired, when an x value is not numeric, when a
	 * y value is not a string, when a value is negative, or when no vote was
	 * cast at all (total 0).
	 */
	public static function aggregate<Tx, Ty>(data:TrailData<Tx, Ty>):VoteBarAggregate<Tx, Ty> {
		requirePairedData(data);

		final labels:Array<String> = [];
		final sums:Array<Float> = [];
		final representatives:Array<{x:Tx, y:Ty}> = [];
		final categoryIndexByLabel:Map<String, Int> = new Map();

		for (index in 0...data.x.length) {
			final value = numericValue(data.x[index]);
			final label = categoryLabel(data.y[index]);
			if (value < 0) {
				throw new Exception("A vote bar cannot draw negative values.");
			}
			var categoryIndex = categoryIndexByLabel.get(label);
			if (categoryIndex == null) {
				categoryIndex = labels.length;
				categoryIndexByLabel.set(label, categoryIndex);
				labels.push(label);
				sums.push(0);
				representatives.push({x: data.x[index], y: data.y[index]});
			}
			sums[categoryIndex] += value;
		}

		final categories:Array<VoteBarCategory<Tx, Ty>> = [];
		var total = 0.0;
		var largest = 0.0;
		for (categoryIndex in 0...labels.length) {
			final sum = sums[categoryIndex];
			total += sum;
			largest = Math.max(largest, sum);
			categories.push({
				label: labels[categoryIndex],
				sum: sum,
				x: representatives[categoryIndex].x,
				y: representatives[categoryIndex].y
			});
		}

		if (total <= 0) {
			throw new Exception("A vote bar needs a combined value greater than 0.");
		}

		return {categories: categories, total: total, largest: largest};
	}

	/** The span a vote bar's axes cover: the combined value or the largest category. */
	public static function spanValue<Tx, Ty>(aggregate:VoteBarAggregate<Tx, Ty>, span:VoteBarSpan):Float {
		return switch (span) {
			case total: aggregate.total;
			case max: aggregate.largest;
		}
	}

	/** The requested span, defaulting to `total`. */
	public static function spanMode(style:TrailStyle):VoteBarSpan {
		return style.voteBarSpan != null ? style.voteBarSpan : VoteBarSpan.total;
	}

	/** Whether the style asks for the right-edge value axis; defaults to true. */
	public static function showsValueAxis(style:TrailStyle):Bool {
		return style.valueAxis == null || style.valueAxis.show != false;
	}

	public function validateChart():Void {
		setData(trailInfo.data, trailInfo.style);
		positionAxes(trailInfo.axisInfo, trailInfo.style);
	}

	/** Number of times `setData` ran; used by reactivity tests. */
	@:allow(hxchart.tests)
	public var setDataCalls:Int = 0;

	/** Number of times `positionData` ran; used by reactivity tests. */
	@:allow(hxchart.tests)
	public var positionCalls:Int = 0;

	public function setData(newData:TrailData<Tx, Ty>, style:TrailStyle):Void {
		setDataCalls++;
		final aggregateData = aggregate(newData);
		data = [];
		for (categoryIndex => category in aggregateData.categories) {
			data.push(makeRecord(category, categoryIndex, style));
		}
		applyAlpha(style);
		applyBorder(style);
	}

	function makeRecord(category:VoteBarCategory<Tx, Ty>, categoryIndex:Int, style:TrailStyle):VoteBarDataRec<Tx, Ty> {
		final registeredGroup = style.groups != null ? style.groups.get(category.label) : null;
		final groupIndex = registeredGroup != null ? registeredGroup : categoryIndex;
		return {
			coord: new Point(0, 0),
			width: 0,
			trackStart: 0,
			trackWidth: 0,
			height: 0,
			values: {x: xAccess.fromNumber(category.sum), y: category.y},
			sum: category.sum,
			label: category.label,
			groupIndex: groupIndex,
			color: style.colorPalette[groupIndex],
			alpha: 1,
			borderAlpha: 1,
			borderColor: DEFAULT_BORDER_COLOR,
			borderWidth: DEFAULT_BORDER_WIDTH
		};
	}

	function applyAlpha(style:TrailStyle):Void {
		for (categoryIndex => record in data) {
			final alpha = categoryStyleValue(style.alpha, categoryIndex, record.groupIndex);
			if (alpha != null) {
				record.alpha = alpha;
			}
		}
	}

	function applyBorder(style:TrailStyle):Void {
		final border = style.borderStyle;
		if (border == null) {
			return;
		}
		for (categoryIndex => record in data) {
			final color = categoryStyleValue(border.color, categoryIndex, record.groupIndex);
			if (color != null) {
				record.borderColor = color;
			}
			final alpha = categoryStyleValue(border.alpha, categoryIndex, record.groupIndex);
			if (alpha != null) {
				record.borderAlpha = alpha;
			}
			final thickness = categoryStyleValue(border.thickness, categoryIndex, record.groupIndex);
			if (thickness != null) {
				record.borderWidth = thickness;
			}
		}
	}

	static function categoryStyleValue<T>(value:Null<StyleValue<T>>, categoryIndex:Int, groupIndex:Int):Null<T> {
		if (value == null) {
			return null;
		}
		return switch (value) {
			case Global(entry): entry;
			case PerPoint(entries): categoryIndex < entries.length ? entries[categoryIndex] : null;
			case PerGroup(entries): groupIndex < entries.length ? entries[groupIndex] : null;
		}
	}

	public function positionData(style:TrailStyle):Void {
		positionCalls++;
		final categoryTicks = axes.ticksPerInfo[1];
		if (categoryTicks.length == 0) {
			return;
		}
		final rowSpan = Math.abs(categoryTicks[categoryTicks.length - 1].middlePos.y - categoryTicks[0].middlePos.y);
		final slot = categoryTicks.length > 1 ? rowSpan / (categoryTicks.length - 1) : 0;
		final thickness = slot * SLOT_THICKNESS_SHARE;
		final numeric = numericTickInfoOf(axes.axesInfo[0]);
		final trackStart = numeric != null ? xPositionOf(numeric.min) : 0;
		final trackEnd = numeric != null ? xPositionOf(numeric.max) : trackStart;
		final domainLow = Math.min(trackStart, trackEnd);
		final domainHigh = Math.max(trackStart, trackEnd);
		final trackWidth = domainHigh - domainLow;
		final zeroX = clamp(xPositionOf(0), domainLow, domainHigh);
		for (record in data) {
			final row = TrailCalcs.getCategoricPosFromTick(record.label, categoryTicks);
			if (row == null) {
				continue;
			}
			final endX = clamp(xPositionOf(record.sum), domainLow, domainHigh);
			record.coord = new Point(Math.max(zeroX, endX), row.y - thickness / 2);
			record.width = Math.abs(endX - zeroX);
			record.trackStart = domainLow;
			record.trackWidth = trackWidth;
			record.height = thickness;
		}
	}

	static function clamp(value:Float, low:Float, high:Float):Float {
		return value < low ? low : (value > high ? high : value);
	}

	function xPositionOf(value:Float):Float {
		final xInfo = axes.axesInfo[0];
		final numeric = numericTickInfoOf(xInfo);
		if (numeric == null || numeric.max == numeric.min) {
			return TrailCalcs.calcBarCoordinates(axes.ticksPerInfo[0], value, false);
		}
		final fraction = (value - numeric.min) / (numeric.max - numeric.min);
		return xInfo.start.x + xInfo.tickMargin + fraction * xInfo.tickSpanLength();
	}

	static function numericTickInfoOf(info:AxisInfo):Null<NumericTickInfo> {
		final tickInfo = info.tickInfo;
		return Std.isOfType(tickInfo, NumericTickInfo) ? cast(tickInfo, NumericTickInfo) : null;
	}

	public function positionAxes(axisInfo:Array<AxisInfo>, style:TrailStyle):Void {
		if (axes != null) {
			axes.positionStartPoint();
			axes.setTicks(true);
			positionData(style);
			return;
		}
		axes = new Axis(axisInfo, coordSystem);
		axes.positionStartPoint();
		axes.setTicks(false);
		positionData(style);
	}

	/**
	 * Returns the bar whose rectangle contains `corePoint`. A zero-vote category
	 * has a zero-width bar and is picked on the zero line.
	 */
	public function pick(corePoint:Point, corePerPixel:Float):Null<PickResult<Tx, Ty>> {
		for (categoryIndex => record in data) {
			final inside = corePoint.x >= record.coord.x - record.width && corePoint.x <= record.coord.x
				&& corePoint.y >= record.coord.y && corePoint.y <= record.coord.y + record.height;
			if (!inside) {
				continue;
			}
			return {
				trailId: trailInfo.id,
				pointIndex: categoryIndex,
				groupIndex: record.groupIndex,
				group: record.label,
				values: {x: record.values.x, y: record.values.y},
				color: record.color,
				alpha: record.alpha,
				size: null,
				borderThickness: record.borderWidth,
				corePoint: new Point(record.coord.x - record.width / 2, record.coord.y + record.height / 2)
			};
		}
		return null;
	}

	static function requirePairedData<Tx, Ty>(data:TrailData<Tx, Ty>):Void {
		if (data == null || data.x == null || data.y == null) {
			throw new Exception("Vote bar data needs x and y values.");
		}
		if (data.x.length != data.y.length) {
			throw new Exception("Vote bar 'x' and 'y' need to be the same length.");
		}
	}

	static function numericValue<T>(value:T):Float {
		if (!Std.isOfType(value, Float) && !Std.isOfType(value, Int)) {
			throw new Exception("A vote bar needs numeric x values.");
		}
		return cast value;
	}

	static function categoryLabel<T>(value:T):String {
		if (!Std.isOfType(value, String)) {
			throw new Exception("A vote bar needs categorical y values.");
		}
		return cast value;
	}
}
