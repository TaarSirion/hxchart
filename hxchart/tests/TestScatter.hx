package hxchart.tests;

import hxchart.core.tick.Tick;
import utest.Assert;
import utest.Test;
import hxchart.core.trails.Scatter;
import hxchart.core.trails.TrailInfo;
import hxchart.core.trails.TrailTypes;
import hxchart.core.data.DataLayer.TrailData;
import hxchart.core.axis.Axis;
import hxchart.core.axis.AxisInfo;
import hxchart.core.axis.AxisTypes;
import hxchart.core.tickinfo.NumericTickInfo;
import hxchart.core.coordinates.CoordinateSystem;
import hxchart.core.utils.Point;
import hxchart.core.styling.TrailStyle;

class TestScatter extends Test {
	public function new() {
		super();
	}

	function testCalculateCoordinatesWithTitle() {
		var trailStyle:TrailStyle = {
			colorPalette: [0x000000],
			groups: ["A" => 0]
		};

		var xValues:Map<String, Array<Float>> = new Map<String, Array<Float>>();
		xValues.set("min", [0.]);
		xValues.set("max", [10.]);
		var xTickInfo = new NumericTickInfo(xValues);

		var yValues:Map<String, Array<Float>> = new Map<String, Array<Float>>();
		yValues.set("min", [0.]);
		yValues.set("max", [10.]);
		var yTickInfo = new NumericTickInfo(yValues);

		var xaxisInfo:AxisInfo = {
			type: AxisTypes.linear,
			rotation: 0,
			id: "xaxis",
			tickInfo: xTickInfo,
			title: {text: "X-Axis"},
		};

		var yaxisInfo:AxisInfo = {
			type: AxisTypes.linear,
			rotation: 90,
			id: "yaxis",
			tickInfo: yTickInfo,
			title: {text: "Y-Axis"},
		};

		var chartData:TrailData<Float, Float> = {
			x: [0., 5., 10.],
			y: [0., 5., 10.],
			groups: ["A", "A", "A"]
		};

		var chartInfo:TrailInfo<Float, Float> = {
			data: chartData,
			axisInfo: [xaxisInfo, yaxisInfo],
			type: TrailTypes.scatter,
			style: trailStyle,
			optimizationInfo: null
		};

		var coordSystem = new CoordinateSystem();

		var axes = new Axis(chartInfo.axisInfo, coordSystem);
		axes.positionStartPoint();
		axes.setTicks(false);

		var scatter = new Scatter(chartInfo, axes, coordSystem);

		scatter.setData(chartInfo.data, chartInfo.style);
		scatter.positionData(chartInfo.style);

		Assert.floatEquals(22, scatter.dataByGroup[0][0].coord.x, 0.001, "X coord for data point (0,0) was: " + scatter.dataByGroup[0][0].coord.x);
		Assert.floatEquals(22, scatter.dataByGroup[0][0].coord.y, 0.001, "Y coord for data point (0,0) was: " + scatter.dataByGroup[0][0].coord.y);

		Assert.floatEquals(56, scatter.dataByGroup[0][1].coord.x, 0.001, "X coord for data point (5,5) was: " + scatter.dataByGroup[0][1].coord.x);
		Assert.floatEquals(56, scatter.dataByGroup[0][1].coord.y, 0.001, "Y coord for data point (5,5) was: " + scatter.dataByGroup[0][1].coord.y);

		Assert.floatEquals(90, scatter.dataByGroup[0][2].coord.x, 0.001, "X coord for data point (10,10) was: " + scatter.dataByGroup[0][2].coord.x);
		Assert.floatEquals(90, scatter.dataByGroup[0][2].coord.y, 0.001, "Y coord for data point (10,10) was: " + scatter.dataByGroup[0][2].coord.y);
	}

	function testCalculateCoordinatesNoTitle() {
		var trailStyle:TrailStyle = {
			colorPalette: [0x000000],
			groups: ["A" => 0]
		};

		var xValues:Map<String, Array<Float>> = new Map<String, Array<Float>>();
		xValues.set("min", [0.]);
		xValues.set("max", [10.]);
		var xTickInfo = new NumericTickInfo(xValues);

		var yValues:Map<String, Array<Float>> = new Map<String, Array<Float>>();
		yValues.set("min", [0.]);
		yValues.set("max", [10.]);
		var yTickInfo = new NumericTickInfo(yValues);

		var xaxisInfo:AxisInfo = {
			type: AxisTypes.linear,
			rotation: 0,
			id: "xaxis",
			tickInfo: xTickInfo
		};

		var yaxisInfo:AxisInfo = {
			type: AxisTypes.linear,
			rotation: 90,
			id: "yaxis",
			tickInfo: yTickInfo
		};

		var chartData:TrailData<Float, Float> = {
			x: [0., 5., 10.],
			y: [0., 5., 10.],
			groups: ["A", "A", "A"]
		};

		var chartInfo:TrailInfo<Float, Float> = {
			data: chartData,
			axisInfo: [xaxisInfo, yaxisInfo],
			type: TrailTypes.scatter,
			style: trailStyle,
			optimizationInfo: null
		};

		var coordSystem = new CoordinateSystem();

		var axes = new Axis(chartInfo.axisInfo, coordSystem);
		axes.positionStartPoint();
		axes.setTicks(false);

		var scatter = new Scatter(chartInfo, axes, coordSystem);

		scatter.setData(chartInfo.data, chartInfo.style);
		scatter.positionData(chartInfo.style);

		Assert.floatEquals(10, scatter.dataByGroup[0][0].coord.x, 0.001, "X coord for data point (0,0) was: " + scatter.dataByGroup[0][0].coord.x);
		Assert.floatEquals(10, scatter.dataByGroup[0][0].coord.y, 0.001, "Y coord for data point (0,0) was: " + scatter.dataByGroup[0][0].coord.y);

		Assert.floatEquals(50, scatter.dataByGroup[0][1].coord.x, 0.001, "X coord for data point (5,5) was: " + scatter.dataByGroup[0][1].coord.x);
		Assert.floatEquals(50, scatter.dataByGroup[0][1].coord.y, 0.001, "Y coord for data point (5,5) was: " + scatter.dataByGroup[0][1].coord.y);

		Assert.floatEquals(90, scatter.dataByGroup[0][2].coord.x, 0.001, "X coord for data point (10,10) was: " + scatter.dataByGroup[0][2].coord.x);
		Assert.floatEquals(90, scatter.dataByGroup[0][2].coord.y, 0.001, "Y coord for data point (10,10) was: " + scatter.dataByGroup[0][2].coord.y);
	}

	function createTick(label:String, pos:Float) {
		var tick = new Tick();
		tick.text = label;
		tick.middlePos = new Point(pos, 0);
		return tick;
	}

	function stringScatter():Scatter<String, Float> {
		var chartInfo:TrailInfo<String, Float> = {
			data: {x: ["A", "B", "C"], y: [1., 2., 3.]},
			axisInfo: [{type: categorical, rotation: 0, id: "x"}, {type: linear, rotation: 90, id: "y"}],
			type: scatter
		}
		var coordSystem = new CoordinateSystem();
		return new Scatter(chartInfo, null, coordSystem);
	}

	function numericScatter():Scatter<Float, Float> {
		var chartInfo:TrailInfo<Float, Float> = {
			data: {x: [0., 1., 2.], y: [1., 2., 3.]},
			axisInfo: [{type: linear, rotation: 0, id: "x"}, {type: linear, rotation: 90, id: "y"}],
			type: scatter
		}
		var coordSystem = new CoordinateSystem();
		return new Scatter(chartInfo, null, coordSystem);
	}

	function testCalcXCoord_StringValue_MatchFound() {
		var scatter = stringScatter();
		var ticks:Array<Tick> = [createTick("A", 10), createTick("B", 20)];
		var result = scatter.calcXCoord("A", ticks);
		Assert.notNull(result, "Result should not be null for match found");
		Assert.floatEquals(10, result, 0.001);
	}

	function testCalcXCoord_StringValue_NoMatch() {
		var scatter = stringScatter();
		var ticks:Array<Tick> = [createTick("A", 10), createTick("B", 20)];
		var result = scatter.calcXCoord("C", ticks);
		Assert.isNull(result, "Result should be null for no match");
	}

	function testCalcXCoord_FloatValue_ExactMatch() {
		var scatter = numericScatter();
		var ticks:Array<Tick> = [createTick("0", 0), createTick("5", 50), createTick("10", 100)];
		var result = scatter.calcXCoord(5.0, ticks);
		Assert.notNull(result, "Result should not be null for exact match");
		Assert.floatEquals(50.0, result, 0.001);
	}

	function testCalcXCoord_FloatValue_BetweenTicks() {
		var scatter = numericScatter();
		var ticks1:Array<Tick> = [createTick("0", 0), createTick("10", 100)];
		var result1 = scatter.calcXCoord(5.0, ticks1);
		Assert.notNull(result1, "Result1 should not be null");
		Assert.floatEquals(50.0, result1, 0.001, "Failed for 5.0 between 0 and 10");

		var ticks2:Array<Tick> = [createTick("10", 20), createTick("20", 40)];
		var result2 = scatter.calcXCoord(15.0, ticks2);
		Assert.notNull(result2, "Result2 should not be null");
		Assert.floatEquals(30.0, result2, 0.001, "Failed for 15.0 between 10 and 20");
	}

	function testCalcXCoord_FloatValue_OutsideLower() {
		var scatter = numericScatter();
		var ticks:Array<Tick> = [createTick("10", 100), createTick("20", 200)];
		// Outside the axis range: the linear map extrapolates (the caller
		// clips against the plot area).
		var result = scatter.calcXCoord(5.0, ticks);
		Assert.floatEquals(50.0, result, 0.001);
	}

	function testCalcXCoord_FloatValue_OutsideUpper_MaxTickValue() {
		var scatter = numericScatter();
		var ticks:Array<Tick> = [createTick("0", 0), createTick("10", 100)];
		var result = scatter.calcXCoord(10.0, ticks);
		Assert.notNull(result, "Result should not be null for outside upper (max tick value)");
		Assert.floatEquals(100.0, result, 0.001);
	}

	function testCalcXCoord_DateValue_BetweenTicks() {
		var chartInfo:TrailInfo<Date, Float> = {
			data: {x: [new Date(2025, 0, 1, 0, 0, 0)], y: [1.]},
			axisInfo: [{type: date, rotation: 0, id: "x"}, {type: linear, rotation: 90, id: "y"}],
			type: scatter
		}
		var coordSystem = new CoordinateSystem();
		var scatter = new Scatter(chartInfo, null, coordSystem);

		var d0 = new Date(2025, 0, 1, 0, 0, 0);
		var d10 = new Date(2025, 0, 11, 0, 0, 0);
		var tick0 = createTick("2025-01-01", 0);
		tick0.num = d0.getTime();
		var tick10 = createTick("2025-01-11", 100);
		tick10.num = d10.getTime();
		var ticks:Array<Tick> = [tick0, tick10];

		var mid = new Date(2025, 0, 6, 0, 0, 0);
		var result = scatter.calcXCoord(mid, ticks);
		Assert.notNull(result, "Result should not be null for date between ticks");
		Assert.floatEquals(50.0, result, 0.001);
	}

	function testCalcXCoord_FloatValue_SingleTick_ValueLETick() {
		var scatter = numericScatter();
		var ticks:Array<Tick> = [createTick("5", 50)];
		var result1 = scatter.calcXCoord(5.0, ticks);
		Assert.notNull(result1, "Result should not be null for single tick, value equals tick");
		Assert.floatEquals(50.0, result1, 0.001, "Failed for single tick, value equals tick");

		// A single tick gives no direction: the value snaps to the tick.
		var result2 = scatter.calcXCoord(2.0, ticks);
		Assert.floatEquals(50.0, result2, 0.001, "Single tick degenerates to the tick position");
	}
}
