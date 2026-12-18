package hxchart.tests;

import haxe.Exception;
import hxchart.core.axis.Axis;
import hxchart.core.axis.AxisInfo;
import hxchart.core.axis.AxisTypes;
import hxchart.core.coordinates.CoordinateSystem;
import hxchart.core.data.DataLayer.TrailData;
import hxchart.core.spec.ChartSpec;
import hxchart.core.spec.SpecTools;
import hxchart.core.styling.TrailStyle;
import hxchart.core.styling.ValueFormat;
import hxchart.core.styling.VoteBarSpan;
import hxchart.core.tickinfo.DomainEvent;
import hxchart.core.tickinfo.FixedTickInfo;
import hxchart.core.tickinfo.NumericTickInfo;
import hxchart.core.tickinfo.StringTickInfo;
import hxchart.core.trails.TrailInfo;
import hxchart.core.trails.TrailTypes;
import hxchart.core.trails.VoteBar;
import hxchart.core.utils.Point;
import utest.Assert;

/**
 * Vote bars aggregate (value, category) rows per category and draw one
 * horizontal bar per category whose length is that category's share of the
 * combined value. The value axis labels each bar on the category's row.
 */
class TestVoteBar extends utest.Test {
	static final CATEGORIES = ["bad", "neutral", "good"];

	static function colors(count:Int):Array<Int> {
		return [for (index in 0...count) 0x10000 + index];
	}

	static function spec<Tx, Ty>(data:TrailData<Tx, Ty>, ?style:TrailStyle):ChartSpec<Tx, Ty> {
		return {trails: [{type: voteBar, data: data, style: style}]};
	}

	static function normalized<Tx, Ty>(data:TrailData<Tx, Ty>, ?style:TrailStyle):TrailInfo<Tx, Ty> {
		return SpecTools.normalize(spec(data, style), colors).trails[0];
	}

	static function valueAxisLabels<Tx, Ty>(trailInfo:TrailInfo<Tx, Ty>):Array<String> {
		final tickInfo = trailInfo.valueAxisInfo.tickInfo;
		Assert.isTrue(Std.isOfType(tickInfo, FixedTickInfo), "A vote bar's value axis uses a FixedTickInfo");
		return (cast tickInfo : FixedTickInfo).labels;
	}

	static function xSpan(trailInfo:TrailInfo<Float, String>):{min:Float, max:Float} {
		final values = trailInfo.axisInfo[0].values;
		return {min: cast values[0], max: cast values[1]};
	}

	static function newVoteBar(xValues:Array<Float>, yValues:Array<String>):VoteBar<Float, String> {
		final categories:Array<String> = [];
		for (label in yValues) {
			if (!categories.contains(label)) {
				categories.push(label);
			}
		}
		final coordSystem = new CoordinateSystem();
		coordSystem.start = new Point(0, 0);
		coordSystem.end = new Point(200, 150);
		final xAxisInfo:AxisInfo = {
			id: "x",
			rotation: 0,
			type: AxisTypes.linear,
			tickInfo: new NumericTickInfo(["min" => [0.0], "max" => [10.0]])
		};
		final yAxisInfo:AxisInfo = {
			id: "y",
			rotation: 90,
			type: AxisTypes.categorical,
			tickInfo: new StringTickInfo(categories)
		};
		final groups:Map<String, Int> = new Map();
		for (index in 0...categories.length) {
			groups.set(categories[index], index);
		}
		final trailInfo:TrailInfo<Float, String> = {
			data: {x: xValues, y: yValues},
			type: TrailTypes.voteBar,
			axisInfo: [xAxisInfo, yAxisInfo],
			style: {groups: groups, colorPalette: colors(categories.length)}
		};
		final axes = new Axis([xAxisInfo, yAxisInfo], coordSystem);
		axes.positionStartPoint();
		axes.setTicks(false);
		final bar = new VoteBar(trailInfo, axes, coordSystem);
		bar.validateChart();
		return bar;
	}

	public function testAggregationSumsDuplicateLabelsInFirstAppearanceOrder() {
		final aggregate = VoteBar.aggregate({
			x: [2.0, 4.0, 4.0, 3.0],
			y: ["bad", "neutral", "good", "bad"]
		});
		Assert.same(["bad", "neutral", "good"], [for (category in aggregate.categories) category.label]);
		Assert.floatEquals(5.0, aggregate.categories[0].sum, "Duplicate labels are summed");
		Assert.floatEquals(4.0, aggregate.categories[1].sum);
		Assert.floatEquals(4.0, aggregate.categories[2].sum);
		Assert.floatEquals(13.0, aggregate.total);
		Assert.floatEquals(5.0, aggregate.largest);
	}

	public function testZeroVoteCategoryKeepsItsRow() {
		final trail = normalized({x: [5.0, 0.0, 4.0], y: ["bad", "abstain", "good"]});
		Assert.equals(3, trail.axisInfo[1].values.length, "A zero-vote category keeps its row");
		Assert.equals("abstain", trail.axisInfo[1].values[1]);
		Assert.same(["", "5", "0", "4"], valueAxisLabels(trail));
	}

	public function testIntegerValuesAggregate() {
		final trail = SpecTools.normalize(({
			trails: [{type: voteBar, data: {x: [2, 4, 4, 3], y: ["bad", "neutral", "good", "bad"]}}]
		}: ChartSpec<Int, String>), colors).trails[0];
		Assert.same(["", "5", "4", "4"], valueAxisLabels(trail));
		Assert.floatEquals(13.0, trail.axisInfo[0].tickFormatTotal);
	}

	public function testCategoriesBecomeGroups() {
		final trail = normalized({x: [5.0, 4.0, 4.0], y: CATEGORIES});
		Assert.equals(3, Lambda.count(trail.style.groups));
		Assert.equals(0, trail.style.groups.get("bad"));
		Assert.equals(1, trail.style.groups.get("neutral"));
		Assert.equals(2, trail.style.groups.get("good"));
		Assert.equals(3, trail.style.colorPalette.length);
	}

	public function testTotalSpanIsTheDefault() {
		final trail = normalized({x: [2.0, 4.0, 4.0], y: CATEGORIES});
		final span = xSpan(trail);
		Assert.floatEquals(0.0, span.min, "The bar axis starts at zero");
		Assert.floatEquals(10.0, span.max, "The default span is the combined value");
	}

	public function testMaxSpanUsesTheLargestCategory() {
		final trail = normalized({x: [2.0, 4.0, 4.0], y: CATEGORIES}, {voteBarSpan: VoteBarSpan.max});
		Assert.floatEquals(4.0, xSpan(trail).max, "The max span is the largest category sum");
	}

	public function testPercentValueAxisLabels() {
		final trail = normalized({x: [2.0, 4.0, 4.0], y: CATEGORIES}, {valueAxis: {format: ValueFormat.percent}});
		Assert.same(["", "20 %", "40 %", "40 %"], valueAxisLabels(trail));
	}

	public function testPercentValueAxisLabelsTrimOneDecimal() {
		final trail = normalized({x: [5.0, 4.0, 4.0], y: CATEGORIES}, {valueAxis: {format: ValueFormat.percent}});
		Assert.same(["", "38.5 %", "30.8 %", "30.8 %"], valueAxisLabels(trail));
	}

	public function testPercentValueAxisLabelsFollowTheActiveSpan() {
		final trail = normalized({x: [2.0, 4.0, 4.0], y: CATEGORIES}, {
			voteBarSpan: VoteBarSpan.max,
			valueAxis: {format: ValueFormat.percent}
		});
		Assert.same(["", "50 %", "100 %", "100 %"], valueAxisLabels(trail));
	}

	public function testValueAxisDefaultsToLabelsOnly() {
		final trail = normalized({x: [1.0], y: ["bad"]});
		Assert.notNull(trail.valueAxisInfo, "A vote bar draws a value axis by default");
		Assert.equals(false, trail.valueAxisInfo.showLine, "The value axis line is off by default");
		Assert.equals(false, trail.valueAxisInfo.showTicks, "The value axis tick marks are off by default");
		Assert.isTrue(trail.valueAxisInfo.isValueAxis(), "The value axis sits at the right edge");
	}

	public function testValueAxisCanBeSwitchedOff() {
		final trail = normalized({x: [1.0], y: ["bad"]}, {valueAxis: {show: false}});
		Assert.isNull(trail.valueAxisInfo);
	}

	public function testValueAxisStyleCanEnableLineAndTicks() {
		final trail = normalized({x: [1.0], y: ["bad"]}, {valueAxis: {showLine: true, showTicks: true}});
		Assert.equals(true, trail.valueAxisInfo.showLine);
		Assert.equals(true, trail.valueAxisInfo.showTicks);
	}

	public function testXAxisTickFormatDefaultsToCountAndCanBePercent() {
		final countTrail = normalized({x: [2.0, 4.0, 4.0], y: CATEGORIES});
		Assert.equals(ValueFormat.count, countTrail.axisInfo[0].tickFormat);
		Assert.floatEquals(10.0, countTrail.axisInfo[0].tickFormatTotal);
		final countTickInfo = cast(countTrail.axisInfo[0].tickInfo, NumericTickInfo);
		Assert.floatEquals(0.0, countTickInfo.min, "The bar axis starts at zero");
		Assert.floatEquals(10.0, countTickInfo.max, "The bar axis spans the combined value");

		final percentTrail = normalized({x: [2.0, 4.0, 4.0], y: CATEGORIES}, {valueFormat: ValueFormat.percent});
		Assert.equals(ValueFormat.percent, percentTrail.axisInfo[0].tickFormat);
		Assert.floatEquals(10.0, percentTrail.axisInfo[0].tickFormatTotal);
	}

	public function testPercentBarAxisTicksWriteShares() {
		final trail = normalized({x: [2.0, 4.0, 4.0], y: CATEGORIES}, {valueFormat: ValueFormat.percent});
		final coordSystem = new CoordinateSystem();
		coordSystem.start = new Point(0, 0);
		coordSystem.end = new Point(200, 150);
		final axis = new Axis(trail.axisInfo, coordSystem);
		axis.positionStartPoint();
		axis.setTicks(false);
		final texts = [for (tick in axis.ticksPerInfo[0]) tick.text];
		Assert.isTrue(texts.contains("20 %"), "The 2 of 10 tick reads as a share");
		Assert.isTrue(texts.contains("40 %"), "The 4 of 10 tick reads as a share");
		Assert.isTrue(texts.contains("100 %"), "The combined-value tick reads as a share");
	}

	public function testBarAxisEndsAtTheSpan() {
		final trail = normalized({x: [5.0, 4.0, 4.0], y: CATEGORIES}, {valueFormat: ValueFormat.percent});
		final tickInfo = cast(trail.axisInfo[0].tickInfo, NumericTickInfo);
		Assert.floatEquals(13.0, tickInfo.max, "A 13-vote bar axis ends at 13, not at a rounded 20");
		Assert.equals("13", tickInfo.labels[tickInfo.labels.length - 1], "The last tick is the exact span");
		Assert.equals(tickInfo.labels.length, tickInfo.tickNum);
		for (label in tickInfo.labels) {
			Assert.isTrue(Std.parseFloat(label) <= 13.0, 'Tick $label stays inside the span');
		}

		final coordSystem = new CoordinateSystem();
		coordSystem.start = new Point(0, 0);
		coordSystem.end = new Point(200, 150);
		final axis = new Axis(trail.axisInfo, coordSystem);
		axis.positionStartPoint();
		axis.setTicks(false);
		Assert.equals("100 %", axis.ticksPerInfo[0][axis.ticksPerInfo[0].length - 1].text);
	}

	public function testEveryBarHasAFullLengthTrack() {
		final bar = newVoteBar([2.0, 4.0, 4.0], CATEGORIES);
		final span = bar.axes.axesInfo[0].tickSpanLength();
		for (record in bar.data) {
			Assert.floatEquals(span, record.trackWidth, null, "The track spans the full bar axis");
		}
	}

	public function testDomainClippingKeepsTheTrackAndBarInsideThePlot() {
		final bar = newVoteBar([2.0, 4.0, 4.0], CATEGORIES);
		final xInfo = bar.axes.axesInfo[0];
		xInfo.tickInfo = NumericTickInfo.forDomain(2.0, 8.0, DomainEvent.PanDomain, cast(xInfo.tickInfo, NumericTickInfo));
		bar.axes.positionStartPoint();
		bar.axes.setTicks(false);
		bar.positionData(bar.trailInfo.style);

		final plotStart = xInfo.start.x + xInfo.tickMargin;
		final plotEnd = plotStart + xInfo.tickSpanLength();
		for (record in bar.data) {
			Assert.floatEquals(plotStart, record.trackStart, null, "The track starts at the domain edge");
			Assert.floatEquals(plotEnd - plotStart, record.trackWidth, null, "The track spans the domain");
			Assert.isTrue(record.coord.x - record.width >= plotStart - 0.01, "The bar stays inside the plot");
		}
	}

	public function testValueAxisLabelsShareTheCategoryRows() {
		final trail = normalized({x: [5.0, 4.0, 4.0], y: CATEGORIES}, {valueAxis: {format: ValueFormat.percent}});
		final coordSystem = new CoordinateSystem();
		coordSystem.start = new Point(0, 0);
		coordSystem.end = new Point(200, 150);
		final axisInfos = trail.axisInfo.copy();
		axisInfos.push(trail.valueAxisInfo);
		final axis = new Axis(axisInfos, coordSystem);
		axis.positionStartPoint();
		axis.setTicks(false);

		final categoryTicks = axis.ticksPerInfo[1];
		final valueTicks = axis.ticksPerInfo[2];
		Assert.equals(categoryTicks.length, valueTicks.length, "One value axis label per category row");
		for (index in 0...categoryTicks.length) {
			Assert.floatEquals(categoryTicks[index].middlePos.y, valueTicks[index].middlePos.y, null, 'Row $index aligns');
		}
	}

	public function testBarGeometryUsesTheCategoryRowsAndShares() {
		final bar = newVoteBar([2.0, 4.0, 4.0], CATEGORIES);
		Assert.equals(3, bar.data.length, "One bar per category");
		Assert.floatEquals(0.5, bar.data[0].width / bar.data[1].width, "Bar 2 of 10 is half of bar 4 of 10");

		final categoryTicks = bar.axes.ticksPerInfo[1];
		final slot = (categoryTicks[categoryTicks.length - 1].middlePos.y - categoryTicks[0].middlePos.y) / (categoryTicks.length - 1);
		for (record in bar.data) {
			Assert.floatEquals(slot * VoteBar.SLOT_THICKNESS_SHARE, record.height, null, "Thickness is 2/3 of the slot");
		}
	}

	public function testMaxSpanFillsThePlotWithTheLargestBar() {
		final trail = normalized({x: [2.0, 4.0, 4.0], y: CATEGORIES}, {voteBarSpan: VoteBarSpan.max});
		final coordSystem = new CoordinateSystem();
		coordSystem.start = new Point(0, 0);
		coordSystem.end = new Point(200, 150);
		final axes = new Axis(trail.axisInfo, coordSystem);
		axes.positionStartPoint();
		axes.setTicks(false);
		final bar = new VoteBar(trail, axes, coordSystem);
		bar.validateChart();

		final barAxisSpan = trail.axisInfo[0].tickSpanLength();
		Assert.floatEquals(barAxisSpan, bar.data[1].width, "In max mode the largest category fills the plot");
		Assert.floatEquals(barAxisSpan / 2, bar.data[0].width, "The other categories keep their share of the largest");
	}

	public function testPickReturnsTheCategoryBar() {		final bar = newVoteBar([2.0, 4.0, 4.0], CATEGORIES);
		final record = bar.data[1];
		final point = new Point(record.coord.x - record.width / 2, record.coord.y + record.height / 2);
		final pick = bar.pick(point, 1);
		Assert.notNull(pick);
		Assert.equals("neutral", pick.group);
		Assert.equals(1, pick.groupIndex);
		Assert.floatEquals(4.0, pick.values.x, "The picked bar carries its combined value");
		Assert.equals("neutral", pick.values.y);
	}

	public function testZeroVoteCategoryDrawsAZeroLengthBar() {
		final bar = newVoteBar([5.0, 0.0, 4.0], ["bad", "abstain", "good"]);
		final abstain = bar.data.filter(record -> record.label == "abstain")[0];
		Assert.floatEquals(0.0, abstain.width, "A zero-vote category keeps a zero-length bar");
		Assert.isTrue(abstain.height > 0, "The zero-length bar keeps its row thickness");
	}

	public function testRejectsNegativeValues() {
		Assert.raises(() -> normalized({x: [-1.0], y: ["bad"]}), Exception);
	}

	public function testRejectsATotalOfZero() {
		Assert.raises(() -> normalized({x: [0.0, 0.0], y: ["bad", "good"]}), Exception);
	}

	public function testRejectsNonNumericXValues() {
		Assert.raises(() -> SpecTools.normalize(({
			trails: [{type: voteBar, data: {x: ["2", "4"], y: ["bad", "good"]}}]
		}: ChartSpec<String, String>)), Exception);
	}

	public function testRejectsNonCategoricalYValues() {
		Assert.raises(() -> SpecTools.normalize(({
			trails: [{type: voteBar, data: {x: [2.0, 4.0], y: [1.0, 2.0]}}]
		}: ChartSpec<Float, Float>)), Exception);
	}

	public function testRejectsWrongAxisTypesWhenTheBarIsCreated() {
		final trail = SpecTools.normalize(({
			axes: [{id: "x", type: AxisTypes.categorical}, {id: "y"}],
			trails: [{type: voteBar, data: {x: [2.0], y: ["bad"]}}]
		}: ChartSpec<Float, String>), colors).trails[0];
		final coordSystem = new CoordinateSystem();
		coordSystem.start = new Point(0, 0);
		coordSystem.end = new Point(200, 150);
		final axes = new Axis(trail.axisInfo, coordSystem);
		axes.positionStartPoint();
		axes.setTicks(false);
		Assert.raises(() -> new VoteBar(trail, axes, coordSystem), Exception);
	}

	public function testRejectsUnpairedData() {
		Assert.raises(() -> SpecTools.normalize(({
			trails: [{type: voteBar, data: {x: [2.0, 4.0], y: ["bad"]}}]
		}: ChartSpec<Float, String>)), Exception);
	}

	public function testRejectsMissingData() {
		Assert.raises(() -> SpecTools.normalize(({
			trails: [{type: voteBar, data: {x: null, y: ["bad"]}}]
		}: ChartSpec<Float, String>)), Exception);
	}

	public function testCategoryGroupsFollowTheChartRegistry() {
		final chartSpec:ChartSpec<Float, String> = {
			axes: [{id: "x", rotation: 0}, {id: "y", rotation: 90}, {id: "voteX", rotation: 0}, {id: "voteY", rotation: 90}],
			trails: [
				{type: pie, data: {x: [1.0, 1.0], y: ["a", "b"]}, axisIds: ["x", "y"]},
				{type: voteBar, data: {x: [2.0, 4.0], y: ["bad", "good"]}, axisIds: ["voteX", "voteY"]}
			]
		};
		final trail = SpecTools.normalize(chartSpec, colors).trails[1];
		Assert.equals(2, trail.style.groups.get("bad"), "A vote-bar category keeps its chart-wide group index");

		final coordSystem = new CoordinateSystem();
		coordSystem.start = new Point(0, 0);
		coordSystem.end = new Point(200, 150);
		final axes = new Axis(trail.axisInfo, coordSystem);
		axes.positionStartPoint();
		axes.setTicks(false);
		final bar = new VoteBar(trail, axes, coordSystem);
		bar.validateChart();

		final bad = bar.data[0];
		Assert.equals(2, bad.groupIndex, "The record carries the registry index, not the row index");
		Assert.equals(0x10002, bad.color, "The bar colour follows the registry index");
		final pick = bar.pick(new Point(bad.coord.x - bad.width / 2, bad.coord.y + bad.height / 2), 1);
		Assert.notNull(pick);
		Assert.equals(2, pick.groupIndex, "Picking reports the registry group index");
		Assert.equals(0, pick.pointIndex, "Picking keeps the category row index separate");
	}

	public function testRejectsASecondVoteBarOnTheSameAxes() {
		Assert.raises(() -> SpecTools.normalize(({
			trails: [
				{type: voteBar, data: {x: [2.0], y: ["bad"]}, id: "first"},
				{type: voteBar, data: {x: [4.0], y: ["good"]}, id: "second"}
			]
		}: ChartSpec<Float, String>)), Exception);
	}

	public function testRejectsAVoteBarSharingAxesWithAnotherTrail() {
		Assert.raises(() -> SpecTools.normalize(({
			trails: [
				{type: voteBar, data: {x: [2.0], y: ["bad"]}},
				{type: bar, data: {x: [4.0], y: ["good"]}}
			]
		}: ChartSpec<Float, String>)), Exception);
	}
}
