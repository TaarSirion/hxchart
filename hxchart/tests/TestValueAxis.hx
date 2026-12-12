package hxchart.tests;

import hxchart.core.axis.Axis;
import hxchart.core.axis.AxisInfo;
import hxchart.core.axis.AxisTypes;
import hxchart.core.coordinates.CoordinateSystem;
import hxchart.core.styling.ValueFormat;
import hxchart.core.tickinfo.FixedTickInfo;
import hxchart.core.tickinfo.NumericTickInfo;
import hxchart.core.tickinfo.StringTickInfo;
import hxchart.core.tickinfo.TickInfo;
import hxchart.core.utils.CompassOrientation;
import hxchart.core.utils.Point;
import utest.Assert;
import utest.Test;

/**
 * The value axis is a rotation-90 `AxisInfo` with `labelSide: E`: its line sits
 * on the plot's right edge, its ticks mirror the category axis' rows, and its
 * labels grow the horizontal axis' `endMargin`.
 */
class TestValueAxis extends Test {
	/** Category rows including the empty centering slot StringTickInfo prepends. */
	static final CATEGORY_LABELS = ["", "bad", "neutral", "good"];
	/** One value-axis label per category row, same empty leading slot. */
	static final VALUE_LABELS = ["", "5", "4", "4"];

	private function makeCoordinateSystem():CoordinateSystem {
		final cs = new CoordinateSystem();
		cs.start = new Point(0, 0);
		cs.end = new Point(200, 150);
		return cs;
	}

	private function plotXAxis(?endMargin:Null<Float>, ?tickInfo:TickInfo, ?tickFormat:ValueFormat, ?tickFormatTotal:Float):AxisInfo {
		return {
			id: "x",
			rotation: 0,
			tickMargin: 10,
			endMargin: endMargin,
			tickInfo: tickInfo != null ? tickInfo : new NumericTickInfo(["min" => [0], "max" => [4]]),
			tickFormat: tickFormat,
			tickFormatTotal: tickFormatTotal,
			type: AxisTypes.linear
		};
	}

	private function plotYAxis(?withTitle:Bool):AxisInfo {
		return {
			id: "y",
			rotation: 90,
			tickMargin: 10,
			tickInfo: new StringTickInfo(["bad", "neutral", "good"]),
			type: AxisTypes.categorical,
			title: withTitle == true ? {text: "Category"} : null
		};
	}

	private function valueAxis(?tickInfo:TickInfo, ?showLine:Bool, ?showTicks:Bool, ?labelSide:CompassOrientation):AxisInfo {
		return {
			id: "value",
			rotation: 90,
			labelSide: labelSide != null ? labelSide : CompassOrientation.E,
			tickMargin: 10,
			tickInfo: tickInfo != null ? tickInfo : new FixedTickInfo(VALUE_LABELS),
			showLine: showLine,
			showTicks: showTicks,
			type: AxisTypes.categorical
		};
	}

	private function ticksOf(axis:Axis, index:Int):Array<hxchart.core.tick.Tick> {
		return axis.ticksPerInfo[index];
	}

	function testFixedTickInfoKeepsDuplicateLabels() {
		final info = new FixedTickInfo(["", "4", "4"]);
		Assert.equals(3, info.tickNum, "FixedTickInfo takes the label list length as tickNum");
		Assert.same(["", "4", "4"], info.labels, "FixedTickInfo keeps duplicate labels verbatim");
		Assert.equals(0, info.zeroIndex);
		Assert.isFalse(info.useSubTicks, "FixedTickInfo has no subtick machinery");
	}

	function testValueAxisSitsOnPlotRightEdge() {
		final x = plotXAxis(20);
		final y = plotYAxis();
		final value = valueAxis();
		final axis = new Axis([x, y, value], makeCoordinateSystem());
		axis.positionStartPoint();
		axis.setTicks(false);

		// Plot width 200, right inset 20 -> the line is on the plot's right edge.
		Assert.floatEquals(180, value.start.x, 0.001, "Value axis line sits on the plot's right edge");
		Assert.floatEquals(0, value.start.y, 0.001, "Value axis starts at the vertical plot axis' bottom");
		Assert.floatEquals(150, value.length, 0.001, "Value axis mirrors the vertical plot axis' length");
		Assert.floatEquals(y.tickMargin, value.tickMargin, 0.001, "Value axis copies the vertical plot axis' tickMargin");
		Assert.floatEquals(180, value.end.x, 0.001);
		Assert.floatEquals(150, value.end.y, 0.001);
		Assert.isTrue(value.isValueAxis(), "Rotation 90 plus labelSide E is a value axis");

		for (tick in ticksOf(axis, 2)) {
			Assert.equals(CompassOrientation.E, tick.labelPosition, "Value axis labels sit east of the line");
		}
	}

	function testValueAxisTickRowsMatchCategoryRows() {
		final x = plotXAxis(20);
		final y = plotYAxis();
		final value = valueAxis();
		final axis = new Axis([x, y, value], makeCoordinateSystem());
		axis.positionStartPoint();
		axis.setTicks(false);

		final categoryTicks = ticksOf(axis, 1);
		final valueTicks = ticksOf(axis, 2);
		Assert.equals(categoryTicks.length, valueTicks.length, "One value label per category row");
		for (i in 0...categoryTicks.length) {
			Assert.floatEquals(categoryTicks[i].middlePos.y, valueTicks[i].middlePos.y, 0.001,
				'Value tick $i must land on category row $i');
		}
	}

	function testEndMarginShrinksHorizontalTickSpan() {
		final symmetric = new Axis([plotXAxis(), plotYAxis(), valueAxis()], makeCoordinateSystem());
		symmetric.positionStartPoint();
		symmetric.setTicks(false);
		final symmetricTicks = ticksOf(symmetric, 0);
		Assert.floatEquals(10, symmetricTicks[0].middlePos.x, 0.001, "Near tick margin stays the tickMargin");
		Assert.floatEquals(190, symmetricTicks[symmetricTicks.length - 1].middlePos.x, 0.001,
			"Without an endMargin the far inset defaults to tickMargin");

		final narrowed = new Axis([plotXAxis(25), plotYAxis(), valueAxis()], makeCoordinateSystem());
		narrowed.positionStartPoint();
		narrowed.setTicks(false);
		final narrowedTicks = ticksOf(narrowed, 0);
		Assert.floatEquals(10, narrowedTicks[0].middlePos.x, 0.001);
		Assert.floatEquals(175, narrowedTicks[narrowedTicks.length - 1].middlePos.x, 0.001,
			"The far tick sits at length - endMargin");
		Assert.floatEquals(41.25, narrowedTicks[1].middlePos.x - narrowedTicks[0].middlePos.x, 0.001,
			"The tick span shrinks by the endMargin");
	}

	function testPercentTickText() {
		final x = plotXAxis(20, new NumericTickInfo(["ticks" => [0, 5, 13]]), ValueFormat.percent, 13);
		final axis = new Axis([x, plotYAxis()], makeCoordinateSystem());
		axis.positionStartPoint();
		axis.setTicks(false);

		final ticks = ticksOf(axis, 0);
		Assert.equals("0 %", ticks[0].text);
		Assert.equals("38.5 %", ticks[1].text, "One decimal, no trailing .0");
		Assert.equals("100 %", ticks[2].text);

		final xTen = plotXAxis(20, new NumericTickInfo(["ticks" => [0, 4, 10]]), ValueFormat.percent, 10);
		final axisTen = new Axis([xTen, plotYAxis()], makeCoordinateSystem());
		axisTen.positionStartPoint();
		axisTen.setTicks(false);
		Assert.equals("40 %", ticksOf(axisTen, 0)[1].text, "A whole share drops the decimal");

		// `count` keeps the tick info's own text.
		final xCount = plotXAxis(20, new NumericTickInfo(["ticks" => [0, 5, 13]]), ValueFormat.count, 13);
		final axisCount = new Axis([xCount, plotYAxis()], makeCoordinateSystem());
		axisCount.positionStartPoint();
		axisCount.setTicks(false);
		Assert.equals("5", ticksOf(axisCount, 0)[1].text);
	}

	function testPercentLeavesNonNumericTickInfosUntouched() {
		final x = plotXAxis(20, new StringTickInfo(["a", "b"]), ValueFormat.percent, 13);
		final axis = new Axis([x, plotYAxis()], makeCoordinateSystem());
		axis.positionStartPoint();
		axis.setTicks(false);
		final ticks = ticksOf(axis, 0);
		Assert.equals("a", ticks[1].text, "A non-numeric tick info keeps its labels");
	}

	function testPercentFormatsFixedTickInfoNumbers() {
		final value = valueAxis();
		value.tickFormat = ValueFormat.percent;
		value.tickFormatTotal = 13;
		final axis = new Axis([plotXAxis(20), plotYAxis(), value], makeCoordinateSystem());
		axis.positionStartPoint();
		axis.setTicks(false);
		final texts = [for (tick in ticksOf(axis, 2)) tick.text];
		Assert.same(["", "38.5 %", "30.8 %", "30.8 %"], texts,
			"Fixed count labels format like numeric ones; the empty slot stays empty");
	}

	function testPercentKeepsDateLikeLabelsAndMissingTotal() {
		final x = plotXAxis(20, new StringTickInfo(["2025-01-01"]), ValueFormat.percent, 13);
		final dates = new Axis([x, plotYAxis()], makeCoordinateSystem());
		dates.positionStartPoint();
		dates.setTicks(false);
		Assert.equals("2025-01-01", ticksOf(dates, 0)[1].text,
			"A numeric prefix is not a plain number and must stay verbatim");

		final value = valueAxis();
		value.tickFormat = ValueFormat.percent;
		final noTotal = new Axis([plotXAxis(20), plotYAxis(), value], makeCoordinateSystem());
		noTotal.positionStartPoint();
		noTotal.setTicks(false);
		Assert.same(VALUE_LABELS, [for (tick in ticksOf(noTotal, 2)) tick.text],
			"Without a total there is no share to compute");
	}

	function testFixedTickInfoPositionsLikeStringTickInfo() {
		final fixedXAxis = plotXAxis();
		final fixedYAxis = plotYAxis();
		final fixedInfo = new FixedTickInfo(["", "4", "4"]);
		final fixedAxis = new Axis([fixedXAxis, fixedYAxis, valueAxis(fixedInfo)], makeCoordinateSystem());
		fixedAxis.positionStartPoint();
		fixedAxis.setTicks(false);

		final stringXAxis = plotXAxis();
		final stringYAxis = plotYAxis();
		final stringAxis = new Axis([stringXAxis, stringYAxis, valueAxis(new StringTickInfo(["4", "other"]))],
			makeCoordinateSystem());
		stringAxis.positionStartPoint();
		stringAxis.setTicks(false);

		final fixedTicks = ticksOf(fixedAxis, 2);
		final stringTicks = ticksOf(stringAxis, 2);
		Assert.equals(3, fixedTicks.length, "Duplicate labels are not collapsed");
		Assert.same(["", "4", "4"], [for (tick in fixedTicks) tick.text]);
		Assert.equals(stringTicks.length, fixedTicks.length, "Same label count as the StringTickInfo");
		for (i in 0...fixedTicks.length) {
			Assert.floatEquals(stringTicks[i].middlePos.y, fixedTicks[i].middlePos.y, 0.001,
				'Fixed tick $i must land on the StringTickInfo row');
		}
	}

	function testLineAndTickSwitchesDoNotChangeCoreLayout() {
		final plain = new Axis([plotXAxis(20), plotYAxis(), valueAxis()], makeCoordinateSystem());
		plain.positionStartPoint();
		plain.setTicks(false);
		final plainTicks = ticksOf(plain, 2);

		final switchedValue = valueAxis(null, false, false);
		final switched = new Axis([plotXAxis(20), plotYAxis(), switchedValue], makeCoordinateSystem());
		switched.positionStartPoint();
		switched.setTicks(false);
		final switchedTicks = ticksOf(switched, 2);

		Assert.isFalse(switchedValue.showLine, "showLine: false is carried on the info");
		Assert.isFalse(switchedValue.showTicks, "showTicks: false is carried on the info");
		Assert.equals(plainTicks.length, switchedTicks.length, "The switches do not remove core ticks");
		for (i in 0...plainTicks.length) {
			Assert.equals(plainTicks[i].text, switchedTicks[i].text);
			Assert.floatEquals(plainTicks[i].middlePos.y, switchedTicks[i].middlePos.y, 0.001,
				"The switches do not move ticks");
		}

		final defaults = valueAxis();
		Assert.isNull(defaults.showLine, "showLine defaults to null (backend draws the line)");
		Assert.isNull(defaults.showTicks, "showTicks defaults to null (backend draws the marks)");
	}

	function testLabelSideOtherThanEastKeepsZeroCrossingPlacement() {
		final x = plotXAxis();
		final y = plotYAxis();
		y.labelSide = CompassOrientation.N;
		final axis = new Axis([x, y], makeCoordinateSystem());
		axis.positionStartPoint();
		axis.setTicks(false);

		Assert.isFalse(y.isValueAxis(), "Only labelSide E turns a vertical axis into a value axis");
		Assert.floatEquals(10, y.start.x, 0.001, "The axis still anchors to the zero crossing");
		for (tick in ticksOf(axis, 1)) {
			Assert.equals(CompassOrientation.N, tick.labelPosition);
		}
	}

	function testValueAxisDoesNotAnchorTheZeroPoint() {
		final value = valueAxis();
		final axis = new Axis([plotXAxis(), value], makeCoordinateSystem());
		axis.positionStartPoint();

		// Without a plot vertical axis the zero point stays centered; a value
		// axis must not pull it to its own zero slot.
		Assert.floatEquals(75, axis.zeroPoint.y, 0.001);
		Assert.floatEquals(0, value.start.y, 0.001);
		Assert.floatEquals(150, value.length, 0.001);
	}

	function testEndMarginSurvivesTitleReservation() {
		final x = plotXAxis(20);
		final y = plotYAxis(true);
		final value = valueAxis();
		final axis = new Axis([x, y, value], makeCoordinateSystem());
		axis.positionStartPoint();

		// The vertical axis title reserves titleSpace (12) on the left: the
		// plot shifts right and loses that width, the right edge stays put.
		Assert.floatEquals(12, x.start.x, 0.001, "Title reservation shifts the plot's left edge");
		Assert.floatEquals(188, x.length, 0.001, "Title reservation shrinks the plot width");
		Assert.floatEquals(180, value.start.x, 0.001, "endMargin still holds the right gutter");
	}

	function testEndMarginAtOrBeyondAxisLengthClampsToZeroWidth() {
		final x = plotXAxis(500);
		final axis = new Axis([x, plotYAxis()], makeCoordinateSystem());
		axis.positionStartPoint();
		axis.setTicks(false);

		Assert.equals(0.0, x.tickSpanLength(), "An oversized endMargin clamps the tick span to zero");
		for (tick in ticksOf(axis, 0)) {
			Assert.isTrue(Math.isFinite(tick.middlePos.x), "A clamped span must not produce non-finite ticks");
			Assert.floatEquals(10, tick.middlePos.x, 0.001, "Zero-width plot keeps every tick at the near inset");
		}
	}
}
