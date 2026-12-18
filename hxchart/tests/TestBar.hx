// Haxe unit tests for Bar charts, updated for the typed data/styling pipeline.
package hxchart.tests;

import hxchart.core.trails.TrailTypes;
import utest.Assert;
import hxchart.core.trails.Bar;
import hxchart.core.trails.TrailInfo;
import hxchart.core.axis.Axis;
import hxchart.core.coordinates.CoordinateSystem;
import hxchart.core.styling.TrailStyle;
import hxchart.core.data.DataLayer.TrailData;
import hxchart.core.axis.AxisInfo;
import hxchart.core.axis.AxisTypes;
import hxchart.core.tickinfo.DomainEvent;
import hxchart.core.tickinfo.NumericTickInfo;
import hxchart.core.tickinfo.StringTickInfo;
import haxe.Exception;
import hxchart.core.styling.PositionOptions.PositionOption;
import hxchart.core.tick.Tick;
import hxchart.core.utils.Point;

class TestBar extends utest.Test {
	/**
	 * Creates a horizontal bar chart: X linear (Float), Y categorical (String).
	 */
	static function newBar(style:TrailStyle, xData:Array<Float>, yData:Array<String>, groups:Array<String>):Bar<Float, String> {
		var coordSystem = new CoordinateSystem();
		var xN:Map<String, Array<Float>> = new Map();
		xN.set("min", [0.]);
		xN.set("max", [10.]);
		var xTickInfo = new NumericTickInfo(xN);
		var yTickInfo = new StringTickInfo(["A", "B", "C"]);
		var xAxisInfo:AxisInfo = {type: linear, rotation: 0, id: "xaxis", tickInfo: xTickInfo};
		var yAxisInfo:AxisInfo = {type: categorical, rotation: 90, id: "yaxis", tickInfo: yTickInfo};
		var axes = new Axis([xAxisInfo, yAxisInfo], coordSystem);
		var trailInfo:TrailInfo<Float, String> = {
			data: {x: xData, y: yData, groups: groups},
			axisInfo: [xAxisInfo, yAxisInfo],
			type: TrailTypes.bar,
			style: style,
			optimizationInfo: null
		};
		var bar = new Bar(trailInfo, axes, coordSystem);
		return bar;
	}

	/**
	 * Creates a vertical bar chart: X categorical (String), Y linear (Float).
	 */
	function newVerticalBar(style:TrailStyle, xData:Array<String>, yData:Array<Float>, groups:Array<String>):Bar<String, Float> {
		var coordSystem = new CoordinateSystem();
		var xTickInfo = new StringTickInfo(["CatX1", "CatX2", "CatX3"]);
		var yNumericValues:Map<String, Array<Float>> = new Map();
		yNumericValues.set("min", [0.]);
		yNumericValues.set("max", [100.]);
		var yTickInfo = new NumericTickInfo(yNumericValues);
		var xAxisInfo:AxisInfo = {type: categorical, rotation: 0, id: "xcat", tickInfo: xTickInfo};
		var yAxisInfo:AxisInfo = {type: linear, rotation: 90, id: "ylin", tickInfo: yTickInfo};
		var axes = new Axis([xAxisInfo, yAxisInfo], coordSystem);
		var trailInfo:TrailInfo<String, Float> = {
			data: {x: xData, y: yData, groups: groups},
			axisInfo: [xAxisInfo, yAxisInfo],
			type: TrailTypes.bar,
			style: style,
			optimizationInfo: null
		};
		var bar = new Bar(trailInfo, axes, coordSystem);
		return bar;
	}

	public function testInitialEmpty() {
		var bar = newBar({groups: new Map(), colorPalette: []}, [], [], []);
		bar.setData({x: [], y: [], groups: []}, bar.trailInfo.style);
		Assert.equals(0, bar.dataByGroup.length, "Bar chart should have 0 data groups initially");
	}

	public function testSetDataSingleGroup() {
		var style:TrailStyle = {groups: ["Group1" => 0], colorPalette: [0xFF0000]};
		var bar = newBar(style, [1.0, 2.0, 3.0], ["A", "A", "A"], ["Group1", "Group1", "Group1"]);
		bar.setData({x: [1.0, 2.0, 3.0], y: ["A", "A", "A"], groups: ["Group1", "Group1", "Group1"]}, style);

		Assert.equals(1, bar.dataByGroup.length, "Bar chart should have 1 data group");
		Assert.equals(3, bar.dataByGroup[0].length, "Group1 should have 3 data records");
		Assert.equals("A", bar.dataByGroup[0][0].values.y);
		Assert.floatEquals(1.0, bar.dataByGroup[0][0].values.x);
	}

	public function testSetDataMultipleGroups() {
		var style:TrailStyle = {groups: ["Group1" => 0, "Group2" => 1], colorPalette: [0xFF0000, 0x00FF00]};
		var bar = newBar(style, [1.0, 2.0, 1.5, 2.5], ["A", "B", "A", "B"], ["Group1", "Group1", "Group2", "Group2"]);
		bar.setData({x: [1.0, 2.0, 1.5, 2.5], y: ["A", "B", "A", "B"], groups: ["Group1", "Group1", "Group2", "Group2"]}, style);

		Assert.equals(2, bar.dataByGroup.length, "Bar chart should have 2 data groups");
		Assert.equals(2, bar.dataByGroup[0].length, "Group1 should have 2 data records");
		Assert.equals(2, bar.dataByGroup[1].length, "Group2 should have 2 data records");
		Assert.equals("A", bar.dataByGroup[0][0].values.y);
		Assert.floatEquals(1.0, bar.dataByGroup[0][0].values.x);
		Assert.equals("B", bar.dataByGroup[1][1].values.y);
		Assert.floatEquals(2.5, bar.dataByGroup[1][1].values.x);
	}

	public function testSetDataEmpty() {
		var bar = newBar({groups: ["Group1" => 0], colorPalette: [0xFF0000]}, [1.0, 2.0], ["A", "B"], ["Group1", "Group1"]);
		bar.setData({x: [1.0, 2.0], y: ["A", "B"], groups: ["Group1", "Group1"]}, bar.trailInfo.style);
		Assert.equals(1, bar.dataByGroup.length);

		var emptyStyle:TrailStyle = {groups: new Map(), colorPalette: []};
		bar.setData({x: [], y: [], groups: []}, emptyStyle);
		Assert.equals(0, bar.dataByGroup.length, "Bar chart should have 0 data groups after setting empty data");
	}

	public function testConstructorInvalidAxesLinearLinear() {
		var linearTickValues:Map<String, Array<Float>> = new Map();
		linearTickValues.set("min", [0.]);
		linearTickValues.set("max", [10.]);
		var linearTickInfo = new NumericTickInfo(linearTickValues);
		var xA:AxisInfo = {type: linear, rotation: 0, id: "x", tickInfo: linearTickInfo};
		var yA:AxisInfo = {type: linear, rotation: 90, id: "y", tickInfo: linearTickInfo};
		var info:TrailInfo<Float, Float> = {
			data: {x: [1.0], y: [1.0]},
			axisInfo: [xA, yA],
			type: TrailTypes.bar,
			style: {groups: new Map(), colorPalette: []},
			optimizationInfo: null
		};
		var coord = new CoordinateSystem();
		var axes = new Axis([xA, yA], coord);
		Assert.raises(function() {
			new Bar(info, axes, coord);
		}, haxe.Exception);
	}

	public function testConstructorInvalidAxesCategoricalCategorical() {
		var stringTickInfo = new StringTickInfo(["A", "B", "C"]);
		var xA:AxisInfo = {type: categorical, rotation: 0, id: "x", tickInfo: stringTickInfo};
		var yA:AxisInfo = {type: categorical, rotation: 90, id: "y", tickInfo: stringTickInfo};
		var info:TrailInfo<String, String> = {
			data: {x: ["A"], y: ["A"]},
			axisInfo: [xA, yA],
			type: TrailTypes.bar,
			style: {groups: new Map(), colorPalette: []},
			optimizationInfo: null
		};
		var coord = new CoordinateSystem();
		var axes = new Axis([xA, yA], coord);
		Assert.raises(function() {
			new Bar(info, axes, coord);
		}, haxe.Exception);
	}

	public function testConstructorValidAxesLinearCategorical() {
		var bar = newBar({groups: new Map(), colorPalette: []}, [1.0], ["A"], ["G1"]);
		Assert.notNull(bar, "Bar chart should be created with X-linear, Y-categorical axes");
	}

	public function testConstructorValidAxesCategoricalLinear() {
		var bar = newVerticalBar({groups: new Map(), colorPalette: []}, ["CatX1"], [10.0], ["G1"]);
		Assert.notNull(bar, "Bar chart should be created with X-categorical, Y-linear axes");
	}

	public function testSetDataBasicProcessing() {
		var style:TrailStyle = {groups: ["G1" => 0, "G2" => 1], colorPalette: [0xFF0000, 0x00FF00]};
		var bar = newBar(style, [10.0, 20.0, 5.0, 15.0], ["A", "A", "B", "B"], ["G1", "G1", "G2", "G2"]);
		bar.minX = Math.POSITIVE_INFINITY;
		bar.maxX = Math.NEGATIVE_INFINITY;
		bar.setData({x: [10.0, 20.0, 5.0, 15.0], y: ["A", "A", "B", "B"], groups: ["G1", "G1", "G2", "G2"]}, style);

		Assert.equals(2, bar.dataByGroup.length, "Should have 2 groups");
		Assert.equals(2, bar.dataByGroup[0].length, "Group G1 should have 2 records");
		Assert.equals(2, bar.dataByGroup[1].length, "Group G2 should have 2 records");
		Assert.equals("A", bar.dataByGroup[0][0].values.y);
		Assert.floatEquals(10.0, bar.dataByGroup[0][0].values.x);
		Assert.equals(style.colorPalette[0], bar.dataByGroup[0][0].color);
		Assert.equals("B", bar.dataByGroup[1][1].values.y);
		Assert.floatEquals(15.0, bar.dataByGroup[1][1].values.x);
		Assert.equals(style.colorPalette[1], bar.dataByGroup[1][1].color);
		Assert.floatEquals(5.0, bar.minX, "minX should be 5.0");
		Assert.floatEquals(20.0, bar.maxX, "maxX should be 20.0");
	}

	// --- Alpha Styling Tests ---
	public function testSetDataAlphaScalar() {
		var style:TrailStyle = {groups: ["G1" => 0], colorPalette: [0xFF0000], alpha: Global(0.5)};
		var bar = newBar(style, [1.0, 2.0], ["A", "B"], ["G1", "G1"]);
		bar.setData({x: [1.0, 2.0], y: ["A", "B"], groups: ["G1", "G1"]}, style);
		Assert.equals(1, bar.dataByGroup.length);
		Assert.equals(2, bar.dataByGroup[0].length);
		for (rec in bar.dataByGroup[0]) {
			Assert.floatEquals(0.5, rec.alpha, "Alpha should be 0.5 for all records");
		}
	}

	public function testSetDataAlphaArrayPerDataPoint() {
		var alphas = [0.2, 0.4, 0.6];
		var style:TrailStyle = {groups: ["G1" => 0], colorPalette: [0xFF0000], alpha: PerPoint(alphas)};
		var bar = newBar(style, [1.0, 2.0, 3.0], ["A", "B", "C"], ["G1", "G1", "G1"]);
		bar.setData({x: [1.0, 2.0, 3.0], y: ["A", "B", "C"], groups: ["G1", "G1", "G1"]}, style);
		Assert.equals(1, bar.dataByGroup.length);
		Assert.equals(3, bar.dataByGroup[0].length);
		for (i in 0...bar.dataByGroup[0].length) {
			Assert.floatEquals(alphas[i], bar.dataByGroup[0][i].alpha, 'Alpha for record $i incorrect');
		}
	}

	public function testSetDataAlphaArrayPerGroup() {
		var groupAlphas = [0.3, 0.7];
		var style:TrailStyle = {groups: ["G1" => 0, "G2" => 1], colorPalette: [0xFF0000, 0x00FF00], alpha: PerGroup(groupAlphas)};
		var bar = newBar(style, [1.0, 2.0, 3.0, 4.0], ["A", "A", "B", "B"], ["G1", "G1", "G2", "G2"]);
		bar.setData({x: [1.0, 2.0, 3.0, 4.0], y: ["A", "A", "B", "B"], groups: ["G1", "G1", "G2", "G2"]}, style);
		Assert.equals(2, bar.dataByGroup.length);
		Assert.floatEquals(groupAlphas[0], bar.dataByGroup[0][0].alpha, "Alpha for G1 record 0");
		Assert.floatEquals(groupAlphas[0], bar.dataByGroup[0][1].alpha, "Alpha for G1 record 1");
		Assert.floatEquals(groupAlphas[1], bar.dataByGroup[1][0].alpha, "Alpha for G2 record 0");
		Assert.floatEquals(groupAlphas[1], bar.dataByGroup[1][1].alpha, "Alpha for G2 record 1");
	}

	// --- Border Color Styling Tests ---
	public function testSetDataBorderColorScalar() {
		var borderColor = 0xCCCCCC;
		var style:TrailStyle = {groups: ["G1" => 0], colorPalette: [0xFF0000], borderStyle: {color: Global(borderColor)}};
		var bar = newBar(style, [1.0], ["A"], ["G1"]);
		bar.setData({x: [1.0], y: ["A"], groups: ["G1"]}, style);
		Assert.equals(borderColor, bar.dataByGroup[0][0].borderColor);
	}

	public function testSetDataBorderColorArrayPerDataPoint() {
		var borderColors = [0xAAAAAA, 0xBBBBBB];
		var style:TrailStyle = {groups: ["G1" => 0], colorPalette: [0xFF0000], borderStyle: {color: PerPoint(borderColors)}};
		var bar = newBar(style, [1.0, 2.0], ["A", "B"], ["G1", "G1"]);
		bar.setData({x: [1.0, 2.0], y: ["A", "B"], groups: ["G1", "G1"]}, style);
		Assert.equals(borderColors[0], bar.dataByGroup[0][0].borderColor);
		Assert.equals(borderColors[1], bar.dataByGroup[0][1].borderColor);
	}

	public function testSetDataBorderColorArrayPerGroup() {
		var groupBorderColors = [0xCCCCCC, 0xDDDDDD];
		var style:TrailStyle = {groups: ["G1" => 0, "G2" => 1], colorPalette: [0xFF0000, 0x00FF00], borderStyle: {color: PerGroup(groupBorderColors)}};
		var bar = newBar(style, [1.0, 2.0], ["A", "B"], ["G1", "G2"]);
		bar.setData({x: [1.0, 2.0], y: ["A", "B"], groups: ["G1", "G2"]}, style);
		Assert.equals(groupBorderColors[0], bar.dataByGroup[0][0].borderColor); // G1
		Assert.equals(groupBorderColors[1], bar.dataByGroup[1][0].borderColor); // G2
	}

	// --- Border Alpha Styling Tests ---
	public function testSetDataBorderAlphaScalar() {
		var style:TrailStyle = {groups: ["G1" => 0], colorPalette: [0xFF0000], borderStyle: {alpha: Global(0.8)}};
		var bar = newBar(style, [1.0], ["A"], ["G1"]);
		bar.setData({x: [1.0], y: ["A"], groups: ["G1"]}, style);
		Assert.floatEquals(0.8, bar.dataByGroup[0][0].borderAlpha);
	}

	public function testSetDataBorderAlphaArrayPerDataPoint() {
		var borderAlphas = [0.7, 0.9];
		var style:TrailStyle = {groups: ["G1" => 0], colorPalette: [0xFF0000], borderStyle: {alpha: PerPoint(borderAlphas)}};
		var bar = newBar(style, [1.0, 2.0], ["A", "B"], ["G1", "G1"]);
		bar.setData({x: [1.0, 2.0], y: ["A", "B"], groups: ["G1", "G1"]}, style);
		Assert.floatEquals(borderAlphas[0], bar.dataByGroup[0][0].borderAlpha);
		Assert.floatEquals(borderAlphas[1], bar.dataByGroup[0][1].borderAlpha);
	}

	public function testSetDataBorderAlphaArrayPerGroup() {
		var groupBorderAlphas = [0.6, 0.4];
		var style:TrailStyle = {groups: ["G1" => 0, "G2" => 1], colorPalette: [0xFF0000, 0x00FF00], borderStyle: {alpha: PerGroup(groupBorderAlphas)}};
		var bar = newBar(style, [1.0, 2.0], ["A", "B"], ["G1", "G2"]);
		bar.setData({x: [1.0, 2.0], y: ["A", "B"], groups: ["G1", "G2"]}, style);
		Assert.floatEquals(groupBorderAlphas[0], bar.dataByGroup[0][0].borderAlpha); // G1
		Assert.floatEquals(groupBorderAlphas[1], bar.dataByGroup[1][0].borderAlpha); // G2
	}

	// --- Border Thickness Styling Tests ---
	public function testSetDataBorderThicknessScalar() {
		var style:TrailStyle = {groups: ["G1" => 0], colorPalette: [0xFF0000], borderStyle: {thickness: Global(2.5)}};
		var bar = newBar(style, [1.0], ["A"], ["G1"]);
		bar.setData({x: [1.0], y: ["A"], groups: ["G1"]}, style);
		Assert.floatEquals(2.5, bar.dataByGroup[0][0].borderWidth);
	}

	public function testSetDataBorderThicknessArrayPerDataPoint() {
		var borderThicknesses = [1.5, 3.5];
		var style:TrailStyle = {groups: ["G1" => 0], colorPalette: [0xFF0000], borderStyle: {thickness: PerPoint(borderThicknesses)}};
		var bar = newBar(style, [1.0, 2.0], ["A", "B"], ["G1", "G1"]);
		bar.setData({x: [1.0, 2.0], y: ["A", "B"], groups: ["G1", "G1"]}, style);
		Assert.floatEquals(borderThicknesses[0], bar.dataByGroup[0][0].borderWidth);
		Assert.floatEquals(borderThicknesses[1], bar.dataByGroup[0][1].borderWidth);
	}

	public function testSetDataBorderThicknessArrayPerGroup() {
		var groupBorderThicknesses = [0.5, 2.0];
		var style:TrailStyle = {groups: ["G1" => 0, "G2" => 1], colorPalette: [0xFF0000, 0x00FF00], borderStyle: {thickness: PerGroup(groupBorderThicknesses)}};
		var bar = newBar(style, [1.0, 2.0], ["A", "B"], ["G1", "G2"]);
		bar.setData({x: [1.0, 2.0], y: ["A", "B"], groups: ["G1", "G2"]}, style);
		Assert.floatEquals(groupBorderThicknesses[0], bar.dataByGroup[0][0].borderWidth); // G1
		Assert.floatEquals(groupBorderThicknesses[1], bar.dataByGroup[1][0].borderWidth); // G2
	}

	/**
	 * Helper to create mock ticks.
	 */
	static function createMockTicks(axisType:AxisTypes, values:Array<Dynamic>, tickScreenLength:Float, isYAxis:Bool):Array<Tick> {
		var ticks:Array<Tick> = [];
		if (values.length == 0) {
			return ticks;
		}
		var increment = values.length > 1 ? tickScreenLength / (values.length - 1) : tickScreenLength;
		for (i in 0...values.length) {
			var tick = new Tick();
			tick.text = Std.string(values[i]);
			tick.middlePos = isYAxis ? new hxchart.core.utils.Point(0, i * increment) : new hxchart.core.utils.Point(i * increment, 0);
			ticks.push(tick);
		}
		return ticks;
	}

	function prepareAxesTicks<A, B>(bar:hxchart.core.trails.Bar<A, B>, xMockValues:Array<Dynamic>, xTickScreenLength:Float, xZeroIndex:Int,
			xAxisType:AxisTypes, yMockValues:Array<Dynamic>, yTickScreenLength:Float, yZeroIndex:Int, yAxisType:AxisTypes) {
		var xTicks = createMockTicks(xAxisType, xMockValues, xTickScreenLength, false);
		var yTicks = createMockTicks(yAxisType, yMockValues, yTickScreenLength, true);
		bar.trailInfo.axisInfo[0].type = xAxisType;
		bar.trailInfo.axisInfo[1].type = yAxisType;
		if (bar.trailInfo.axisInfo[0].tickInfo == null) {
			bar.trailInfo.axisInfo[0].tickInfo = new NumericTickInfo(new Map());
		}
		if (bar.trailInfo.axisInfo[1].tickInfo == null) {
			bar.trailInfo.axisInfo[1].tickInfo = new NumericTickInfo(new Map());
		}
		bar.trailInfo.axisInfo[0].tickInfo.zeroIndex = xZeroIndex;
		bar.trailInfo.axisInfo[1].tickInfo.zeroIndex = yZeroIndex;
		if (bar.axes == null) {
			bar.axes = new Axis(bar.trailInfo.axisInfo, new CoordinateSystem());
		}
		bar.axes.ticksPerInfo = [xTicks, yTicks];
		bar.axes.axesInfo = bar.trailInfo.axisInfo;
		bar.trailInfo.axisInfo[0].start = new Point(0, 0);
		bar.trailInfo.axisInfo[0].length = xTickScreenLength;
		bar.trailInfo.axisInfo[0].tickMargin = 0;
		bar.trailInfo.axisInfo[1].start = new Point(0, 0);
		bar.trailInfo.axisInfo[1].length = yTickScreenLength;
		bar.trailInfo.axisInfo[1].tickMargin = 0;
	}

	public function testPositionDataHorizontalStacked() {
		var style:TrailStyle = {groups: ["G1" => 0, "G2" => 1], colorPalette: [0xFF0000, 0x00FF00], positionOption: PositionOption.stacked};
		var bar = newBar(style, [10.0, 20.0, 15.0, 5.0], ["CatY1", "CatY2", "CatY1", "CatY2"], ["G1", "G1", "G2", "G2"]);
		bar.minX = Math.POSITIVE_INFINITY;
		bar.maxX = Math.NEGATIVE_INFINITY;
		bar.setData({x: [10.0, 20.0, 15.0, 5.0], y: ["CatY1", "CatY2", "CatY1", "CatY2"], groups: ["G1", "G1", "G2", "G2"]}, style);
		prepareAxesTicks(bar, [0.0, 10.0, 20.0, 30.0], 300.0, 0, linear, ["CatY1", "CatY2"], 100.0, 0, categorical);
		bar.positionData(style);

		Assert.equals(2, bar.dataByGroup.length);
		Assert.equals(2, bar.dataByGroup[0].length);
		Assert.equals(2, bar.dataByGroup[1].length);

		var rec_G1_CatY1 = bar.dataByGroup[0][0];
		Assert.equals("CatY1", rec_G1_CatY1.values.y);
		Assert.floatEquals(10.0, rec_G1_CatY1.values.x);
		Assert.floatEquals(100.0, rec_G1_CatY1.width, 0.01, "G1_CatY1 width");
		Assert.floatEquals(10.0, rec_G1_CatY1.values.acc, 0.01, "G1_CatY1 acc value");
		Assert.floatEquals(100.0, rec_G1_CatY1.coord.x, 0.01, "G1_CatY1 coord.x");

		var rec_G1_CatY2 = bar.dataByGroup[0][1];
		Assert.equals("CatY2", rec_G1_CatY2.values.y);
		Assert.floatEquals(20.0, rec_G1_CatY2.values.x);
		Assert.floatEquals(200.0, rec_G1_CatY2.width, 0.01, "G1_CatY2 width");
		Assert.floatEquals(20.0, rec_G1_CatY2.values.acc, 0.01, "G1_CatY2 acc value");
		Assert.floatEquals(200.0, rec_G1_CatY2.coord.x, 0.01, "G1_CatY2 coord.x");

		var rec_G2_CatY1 = bar.dataByGroup[1][0];
		Assert.equals("CatY1", rec_G2_CatY1.values.y);
		Assert.floatEquals(15.0, rec_G2_CatY1.values.x);
		Assert.floatEquals(150.0, rec_G2_CatY1.width, 0.01, "G2_CatY1 width");
		Assert.floatEquals(10.0 + 15.0, rec_G2_CatY1.values.acc, 0.01, "G2_CatY1 acc value");
		Assert.floatEquals(100.0 + 150.0, rec_G2_CatY1.coord.x, 0.01, "G2_CatY1 coord.x");

		var rec_G2_CatY2 = bar.dataByGroup[1][1];
		Assert.equals("CatY2", rec_G2_CatY2.values.y);
		Assert.floatEquals(5.0, rec_G2_CatY2.values.x);
		Assert.floatEquals(50.0, rec_G2_CatY2.width, 0.01, "G2_CatY2 width");
		Assert.floatEquals(20.0 + 5.0, rec_G2_CatY2.values.acc, 0.01, "G2_CatY2 acc value");
		Assert.floatEquals(200.0 + 50.0, rec_G2_CatY2.coord.x, 0.01, "G2_CatY2 coord.x");

		var expectedHeight = (100.0 / (2 - 1)) * 2 / 3;
		Assert.floatEquals(expectedHeight, rec_G1_CatY1.height, 0.01, "G1_CatY1 height");
		Assert.floatEquals(expectedHeight, rec_G2_CatY1.height, 0.01, "G2_CatY1 height");

		Assert.floatEquals(-33.333, rec_G1_CatY1.coord.y, 0.01, "G1_CatY1 coord.y");
		Assert.floatEquals(66.667, rec_G1_CatY2.coord.y, 0.01, "G1_CatY2 coord.y");
		Assert.floatEquals(-33.333, rec_G2_CatY1.coord.y, 0.01, "G2_CatY1 coord.y");
		Assert.floatEquals(66.667, rec_G2_CatY2.coord.y, 0.01, "G2_CatY2 coord.y");
	}

	public function testPositionDataVerticalStacked() {
		var style:TrailStyle = {groups: ["G1" => 0, "G2" => 1], colorPalette: [0x00FF00, 0x0000FF], positionOption: PositionOption.stacked};
		var bar = newVerticalBar(style, ["CatX1", "CatX2", "CatX1", "CatX2"], [10.0, 20.0, 15.0, 5.0], ["G1", "G1", "G2", "G2"]);
		bar.minY = Math.POSITIVE_INFINITY;
		bar.maxY = Math.NEGATIVE_INFINITY;
		bar.setData({x: ["CatX1", "CatX2", "CatX1", "CatX2"], y: [10.0, 20.0, 15.0, 5.0], groups: ["G1", "G1", "G2", "G2"]}, style);
		// Note: setData's min/max update uses x is Float check for Bar<Float,String>; for vertical
		// the x values are Strings, so minY/maxY are updated from y values.
		prepareAxesTicks(bar, ["CatX1", "CatX2"], 200.0, 0, categorical, [0.0, 10.0, 20.0, 30.0], 300.0, 0, linear);
		bar.positionData(style);

		var expectedWidth = (200.0 / (2 - 1)) * 2 / 3;
		var rec_G1_CatX1 = bar.dataByGroup[0][0];
		Assert.equals("CatX1", rec_G1_CatX1.values.x);
		Assert.floatEquals(10.0, rec_G1_CatX1.values.y);
		Assert.floatEquals(expectedWidth, rec_G1_CatX1.width, 0.01, "G1_CatX1 width");
		Assert.floatEquals(10.0, rec_G1_CatX1.values.acc, 0.01, "G1_CatX1 acc value");
		Assert.floatEquals(100.0, rec_G1_CatX1.height, 0.01, "G1_CatX1 height");
		Assert.floatEquals(100.0, rec_G1_CatX1.coord.y, 0.01, "G1_CatX1 coord.y");

		var rec_G1_CatX2 = bar.dataByGroup[0][1];
		Assert.equals("CatX2", rec_G1_CatX2.values.x);
		Assert.floatEquals(20.0, rec_G1_CatX2.values.y);
		Assert.floatEquals(expectedWidth, rec_G1_CatX2.width, 0.01, "G1_CatX2 width");
		Assert.floatEquals(20.0, rec_G1_CatX2.values.acc, 0.01, "G1_CatX2 acc value");
		Assert.floatEquals(200.0, rec_G1_CatX2.height, 0.01, "G1_CatX2 height");
		Assert.floatEquals(200.0, rec_G1_CatX2.coord.y, 0.01, "G1_CatX2 coord.y");

		var rec_G2_CatX1 = bar.dataByGroup[1][0];
		Assert.equals("CatX1", rec_G2_CatX1.values.x);
		Assert.floatEquals(15.0, rec_G2_CatX1.values.y);
		Assert.floatEquals(expectedWidth, rec_G2_CatX1.width, 0.01, "G2_CatX1 width");
		Assert.floatEquals(10.0 + 15.0, rec_G2_CatX1.values.acc, 0.01, "G2_CatX1 acc value");
		Assert.floatEquals(150.0, rec_G2_CatX1.height, 0.01, "G2_CatX1 height");
		Assert.floatEquals(100.0 + 150.0, rec_G2_CatX1.coord.y, 0.01, "G2_CatX1 coord.y");

		var rec_G2_CatX2 = bar.dataByGroup[1][1];
		Assert.equals("CatX2", rec_G2_CatX2.values.x);
		Assert.floatEquals(5.0, rec_G2_CatX2.values.y);
		Assert.floatEquals(expectedWidth, rec_G2_CatX2.width, 0.01, "G2_CatX2 width");
		Assert.floatEquals(20.0 + 5.0, rec_G2_CatX2.values.acc, 0.01, "G2_CatX2 acc value");
		Assert.floatEquals(50.0, rec_G2_CatX2.height, 0.01, "G2_CatX2 height");
		Assert.floatEquals(200.0 + 50.0, rec_G2_CatX2.coord.y, 0.01, "G2_CatX2 coord.y");

		var x_coord_catx1 = bar.axes.ticksPerInfo[0][0].middlePos.x - expectedWidth / 2;
		var x_coord_catx2 = bar.axes.ticksPerInfo[0][1].middlePos.x - expectedWidth / 2;
		Assert.floatEquals(x_coord_catx1, rec_G1_CatX1.coord.x, 0.01, "G1_CatX1 coord.x");
		Assert.floatEquals(x_coord_catx2, rec_G1_CatX2.coord.x, 0.01, "G1_CatX2 coord.x");
		Assert.floatEquals(x_coord_catx1, rec_G2_CatX1.coord.x, 0.01, "G2_CatX1 coord.x");
		Assert.floatEquals(x_coord_catx2, rec_G2_CatX2.coord.x, 0.01, "G2_CatX2 coord.x");
	}

	public function testZoomedValueDomainClipsTheBarToThePlotBottom() {
		final style:TrailStyle = {groups: ["G1" => 0], colorPalette: [0x00FF00]};
		final xAxisInfo:AxisInfo = {type: categorical, rotation: 0, id: "xcat", tickInfo: new StringTickInfo(["CatX1"])};
		final yAxisInfo:AxisInfo = {
			type: linear,
			rotation: 90,
			id: "ylin",
			tickInfo: NumericTickInfo.forDomain(20.0, 80.0, DomainEvent.ZoomDomain),
			tickMargin: 5
		};
		final trailInfo:TrailInfo<String, Float> = {
			data: {x: ["CatX1"], y: [30.0], groups: ["G1"]},
			axisInfo: [xAxisInfo, yAxisInfo],
			type: TrailTypes.bar,
			style: style
		};
		final coordSystem = new CoordinateSystem();
		final axes = new Axis([xAxisInfo, yAxisInfo], coordSystem);
		axes.positionStartPoint();
		axes.setTicks(false);
		final bar = new Bar(trailInfo, axes, coordSystem);
		bar.setData(trailInfo.data, style);
		bar.positionData(style);

		final record = bar.dataByGroup[0][0];
		final plotBottom = yAxisInfo.start.y + yAxisInfo.tickMargin;
		Assert.floatEquals(plotBottom, record.coord.y - record.height, 0.01, "The bar starts at the domain edge");
		Assert.isTrue(record.coord.y - record.height < axes.ticksPerInfo[1][0].middlePos.y,
			"The bar extends below the first generated tick");
	}

	/**
	 * Mixed-sign stacking: positive values accumulate upward from the zero
	 * line, negative values downward; each side keeps its own running sum.
	 */
	public function testStackedMixedSigns() {
		var style:TrailStyle = {groups: ["G1" => 0, "G2" => 1], colorPalette: [0xFF0000, 0x00FF00]};
		var xTickInfo = new StringTickInfo(["CatX1"]);
		var yTickInfo = new NumericTickInfo(["min" => [-10.0], "max" => [20.0]]);
		var xAxisInfo:AxisInfo = {type: categorical, rotation: 0, id: "xcat", tickInfo: xTickInfo};
		var yAxisInfo:AxisInfo = {type: linear, rotation: 90, id: "ylin", tickInfo: yTickInfo};
		var trailInfo:TrailInfo<String, Float> = {
			data: {x: ["CatX1", "CatX1"], y: [10.0, -4.0], groups: ["G1", "G2"]},
			axisInfo: [xAxisInfo, yAxisInfo],
			type: TrailTypes.bar,
			style: style
		};
		var coordSystem = new CoordinateSystem();
		var axes = new Axis([xAxisInfo, yAxisInfo], coordSystem);
		axes.positionStartPoint();
		axes.setTicks(false);
		var bar = new Bar(trailInfo, axes, coordSystem);
		bar.setData(trailInfo.data, style);
		bar.positionData(style);

		Assert.equals(2, bar.dataByGroup.length);
		final g1 = bar.dataByGroup[0][0];
		final g2 = bar.dataByGroup[1][0];

		// G1 (+10): stacked up from the zero line.
		Assert.equals(10.0, g1.values.acc);
		Assert.isTrue(g1.height > 0, "Positive bar extends upward");

		// G2 (-4): its own negative accumulation, drawn below the zero line.
		Assert.equals(-4.0, g2.values.acc, "Negative values keep their own accumulation");
		Assert.isTrue(g2.height > 0, "Negative bar has a non-zero extent");
		// The negative bar's rect sits directly below the zero line, which is
		// where the positive stack ended.
		Assert.floatEquals(g1.coord.y - g1.height, g2.coord.y, 0.01, "Negative bar starts at the zero line");
	}

	/**
	 * Regression test: a style without `positionOption` must default to stacked
	 * instead of crashing on a null enum in the pattern match.
	 */
	public function testPositionDataDefaultsToStackedWhenOptionMissing() {
		// Vertical orientation (like the demo bar chart), no `positionOption` set.
		var style:TrailStyle = {groups: ["G1" => 0, "G2" => 1], colorPalette: [0x00FF00, 0x0000FF]};
		var bar = newVerticalBar(style, ["CatX1", "CatX2", "CatX1", "CatX2"], [10.0, 20.0, 15.0, 5.0], ["G1", "G1", "G2", "G2"]);
		bar.minY = Math.POSITIVE_INFINITY;
		bar.maxY = Math.NEGATIVE_INFINITY;
		bar.setData({x: ["CatX1", "CatX2", "CatX1", "CatX2"], y: [10.0, 20.0, 15.0, 5.0], groups: ["G1", "G1", "G2", "G2"]}, style);
		prepareAxesTicks(bar, ["CatX1", "CatX2"], 200.0, 0, categorical, [0.0, 10.0, 20.0, 30.0], 300.0, 0, linear);
		bar.positionData(style);

		// Stacked semantics: the second group accumulates on top of the first.
		var rec_G2_CatX1 = bar.dataByGroup[1][0];
		Assert.floatEquals(10.0 + 15.0, rec_G2_CatX1.values.acc, 0.01, "G2_CatX1 acc value");
		Assert.floatEquals(100.0 + 150.0, rec_G2_CatX1.coord.y, 0.01, "G2_CatX1 coord.y");

		// Horizontal orientation, no `positionOption` set.
		var hStyle:TrailStyle = {groups: ["G1" => 0, "G2" => 1], colorPalette: [0xFF0000, 0x00FF00]};
		var hBar = newBar(hStyle, [10.0, 20.0, 15.0, 5.0], ["CatY1", "CatY2", "CatY1", "CatY2"], ["G1", "G1", "G2", "G2"]);
		hBar.minX = Math.POSITIVE_INFINITY;
		hBar.maxX = Math.NEGATIVE_INFINITY;
		hBar.setData({x: [10.0, 20.0, 15.0, 5.0], y: ["CatY1", "CatY2", "CatY1", "CatY2"], groups: ["G1", "G1", "G2", "G2"]}, hStyle);
		prepareAxesTicks(hBar, [0.0, 10.0, 20.0, 30.0], 300.0, 0, linear, ["CatY1", "CatY2"], 100.0, 0, categorical);
		hBar.positionData(hStyle);

		var rec_G2_CatY1 = hBar.dataByGroup[1][0];
		Assert.floatEquals(10.0 + 15.0, rec_G2_CatY1.values.acc, 0.01, "G2_CatY1 acc value");
		Assert.floatEquals(100.0 + 150.0, rec_G2_CatY1.coord.x, 0.01, "G2_CatY1 coord.x");
	}
}
