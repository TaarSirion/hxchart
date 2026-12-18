// Haxe unit tests for core hit testing (PickResult / HitTester).
package hxchart.tests;

import hxchart.core.interaction.PickResult;
import hxchart.core.spec.SpecTools;
import hxchart.core.trails.Bar;
import hxchart.core.trails.Pie;
import hxchart.core.trails.Scatter;
import hxchart.core.trails.TrailInfo;
import hxchart.core.trails.TrailTypes;
import hxchart.core.coordinates.CoordinateSystem;
import hxchart.core.axis.Axis;
import hxchart.core.axis.AxisInfo;
import hxchart.core.axis.AxisTypes;
import hxchart.core.tick.Tick;
import hxchart.core.tickinfo.NumericTickInfo;
import hxchart.core.tickinfo.StringTickInfo;
import hxchart.core.tickinfo.DateTickInfo;
import hxchart.core.styling.TrailStyle;
import hxchart.core.utils.Point;
import utest.Assert;

class TestHitTester extends utest.Test {
	static function newScatter(style:TrailStyle, x:Array<Float>, y:Array<Float>):Scatter<Float, Float> {
		var tickInfo = new NumericTickInfo(["min" => [0.0], "max" => [10.0]]);
		var xAxisInfo:AxisInfo = {type: linear, rotation: 0, id: "x", tickInfo: tickInfo};
		var yAxisInfo:AxisInfo = {type: linear, rotation: 90, id: "y", tickInfo: tickInfo};
		var trailInfo:TrailInfo<Float, Float> = {
			data: {x: x, y: y},
			axisInfo: [xAxisInfo, yAxisInfo],
			type: TrailTypes.scatter,
			style: style,
			id: "scatter"
		};
		var coordSystem = new CoordinateSystem();
		var axes = new Axis([xAxisInfo, yAxisInfo], coordSystem);
		// Generate the ticks once in creation mode; validateChart re-uses them.
		axes.positionStartPoint();
		axes.setTicks(false);
		var scatter = new Scatter(trailInfo, axes, coordSystem);
		scatter.validateChart();
		return scatter;
	}

	static function createMockTicks(axisType:AxisTypes, values:Array<Dynamic>, tickScreenLength:Float, isYAxis:Bool):Array<Tick> {
		var ticks:Array<Tick> = [];
		if (values.length == 0) {
			return ticks;
		}
		var increment = values.length > 1 ? tickScreenLength / (values.length - 1) : tickScreenLength;
		for (i in 0...values.length) {
			var tick = new Tick();
			tick.text = Std.string(values[i]);
			tick.middlePos = isYAxis ? new Point(0, i * increment) : new Point(i * increment, 0);
			ticks.push(tick);
		}
		return ticks;
	}

	static function newVerticalBar(style:TrailStyle, xData:Array<String>, yData:Array<Float>):Bar<String, Float> {
		var xTickInfo = new StringTickInfo(["CatX1", "CatX2"]);
		var yTickInfo = new NumericTickInfo(["min" => [0.0], "max" => [30.0]]);
		var xAxisInfo:AxisInfo = {type: categorical, rotation: 0, id: "xcat", tickInfo: xTickInfo};
		var yAxisInfo:AxisInfo = {type: linear, rotation: 90, id: "ylin", tickInfo: yTickInfo};
		var trailInfo:TrailInfo<String, Float> = {
			data: {x: xData, y: yData, groups: ["G1", "G1"]},
			axisInfo: [xAxisInfo, yAxisInfo],
			type: TrailTypes.bar,
			style: style,
			id: "bar"
		};
		var coordSystem = new CoordinateSystem();
		var axis = new Axis([xAxisInfo, yAxisInfo], coordSystem);
		var bar = new Bar(trailInfo, axis, coordSystem);
		// Vertical bar axes: category ticks across 200 core units, values 0..30
		// across 300 core units, zero at tick 0.
		var xTicks = createMockTicks(categorical, ["CatX1", "CatX2"], 200.0, false);
		var yTicks = createMockTicks(linear, [0.0, 10.0, 20.0, 30.0], 300.0, true);
		bar.trailInfo.axisInfo[0].tickInfo.zeroIndex = 0;
		bar.trailInfo.axisInfo[1].tickInfo.zeroIndex = 0;
		bar.axes.ticksPerInfo = [xTicks, yTicks];
		bar.axes.axesInfo = bar.trailInfo.axisInfo;
		bar.trailInfo.axisInfo[0].start = new Point(0, 0);
		bar.trailInfo.axisInfo[0].length = 200.0;
		bar.trailInfo.axisInfo[0].tickMargin = 0;
		bar.trailInfo.axisInfo[1].start = new Point(0, 0);
		bar.trailInfo.axisInfo[1].length = 300.0;
		bar.trailInfo.axisInfo[1].tickMargin = 0;
		bar.setData(trailInfo.data, style);
		bar.positionData(style);
		return bar;
	}

	static function newPie(style:TrailStyle, x:Array<Float>, y:Array<String>):Pie<Float, String> {
		var xAxisInfo:AxisInfo = {type: linear, rotation: 0, id: "xaxis"};
		var yAxisInfo:AxisInfo = {type: categorical, rotation: 90, id: "yaxis"};
		var trailInfo:TrailInfo<Float, String> = {
			data: {x: x, y: y},
			axisInfo: [xAxisInfo, yAxisInfo],
			type: TrailTypes.pie,
			style: style,
			id: "pie"
		};
		var pie = new Pie(trailInfo, new CoordinateSystem());
		pie.validateChart();
		return pie;
	}

	public function testScatterPickNearestPoint() {
		var style:TrailStyle = {groups: ["1" => 0], colorPalette: [0xFF0000], size: Global(2.0)};
		var scatter = newScatter(style, [5.0, 8.0], [5.0, 8.0]);
		// Point (5, 5) in a 0..10 range over the 0..100 core space -> coord (50, 50).
		var hit = scatter.pick(new Point(50, 50), 1.0);
		Assert.notNull(hit, "Center of a point is hit");
		Assert.equals("scatter", hit.trailId);
		Assert.equals(0, hit.groupIndex);
		Assert.equals(0, hit.pointIndex);
		Assert.equals(5.0, hit.values.x);
		Assert.equals(5.0, hit.values.y);
		Assert.equals("1", hit.group);

		// Outside the point radius (size 2 + border 1, scaled by 1) -> miss.
		Assert.isNull(scatter.pick(new Point(60, 50), 1.0), "Too far away misses");

		// A larger pixel scale widens the effective radius.
		Assert.notNull(scatter.pick(new Point(56, 50), 3.0), "Bigger point radius hits");
	}

	public function testScatterPickPrefersNearest() {
		var style:TrailStyle = {groups: ["1" => 0], colorPalette: [0xFF0000], size: Global(6.0)};
		var scatter = newScatter(style, [4.0, 6.0], [5.0, 5.0]);
		// Both points are within reach of x=50; the nearer one (4.0 -> coord 40) wins.
		var hit = scatter.pick(new Point(49, 50), 1.0);
		Assert.notNull(hit);
		Assert.equals(0, hit.pointIndex, "The nearest point wins");
	}

	public function testBarPickRect() {
		var style:TrailStyle = {groups: ["G1" => 0], colorPalette: [0x00FF00]};
		var bar = newVerticalBar(style, ["CatX1", "CatX2"], [10.0, 20.0]);
		// First bar: bottom-left at (xTickMiddle - width/2, 100), size (133.33, 100).
		var expectedWidth = (200.0 / (2 - 1)) * 2 / 3;
		var left = bar.axes.ticksPerInfo[0][0].middlePos.x - expectedWidth / 2;
		// The value-10 bar spans core y [0, 100] (from the zero line up).
		var hit = bar.pick(new Point(left + expectedWidth / 2, 50.0), 1.0);
		Assert.notNull(hit, "Inside the bar rect is hit");
		Assert.equals("bar", hit.trailId);
		Assert.equals(0, hit.groupIndex);
		Assert.equals(0, hit.pointIndex);
		Assert.equals("CatX1", hit.values.x);
		Assert.equals(10.0, hit.values.y);
		Assert.equals("G1", hit.group);

		// Above the bar top (y > 100), past the right edge, or below zero -> miss.
		Assert.isNull(bar.pick(new Point(left + expectedWidth / 2, 150.0), 1.0), "Above the bar misses");
		Assert.isNull(bar.pick(new Point(left + expectedWidth / 2, -50.0), 1.0), "Below the bar misses");
		Assert.isNull(bar.pick(new Point(left + expectedWidth + 5.0, 50.0), 1.0), "Right of the bar misses");

		// Second bar (CatX2): value 20 spans core y [0, 200].
		var left2 = bar.axes.ticksPerInfo[0][1].middlePos.x - expectedWidth / 2;
		var hit2 = bar.pick(new Point(left2 + expectedWidth / 2, 150.0), 1.0);
		Assert.notNull(hit2);
		Assert.equals(1, hit2.pointIndex);
		Assert.equals(20.0, hit2.values.y);
	}

	static function interpTickInfo(type:AxisTypes):hxchart.core.tickinfo.TickInfo {
		return switch (type) {
			case linear: new NumericTickInfo(["min" => [0.0], "max" => [10.0]]);
			case categorical: new StringTickInfo(["Cat1", "Cat2"]);
			case date: new DateTickInfo(["min" => [new Date(2025, 0, 1, 0, 0, 0)], "max" => [new Date(2025, 2, 1, 0, 0, 0)]]);
		};
	}

	static function newInterpScatter(xType:AxisTypes, yType:AxisTypes):Scatter<Dynamic, Dynamic> {
		var xAxisInfo:AxisInfo = {type: xType, rotation: 0, id: "x", tickInfo: interpTickInfo(xType)};
		var yAxisInfo:AxisInfo = {type: yType, rotation: 90, id: "y", tickInfo: interpTickInfo(yType)};
		var trailInfo:TrailInfo<Dynamic, Dynamic> = {
			data: {x: [], y: []},
			axisInfo: [xAxisInfo, yAxisInfo],
			type: TrailTypes.line,
			style: null,
			id: "line"
		};
		return new Scatter(trailInfo, new Axis([xAxisInfo, yAxisInfo], new CoordinateSystem()), new CoordinateSystem());
	}

	static function record(x:Dynamic, y:Dynamic):hxchart.core.trails.Scatter.ScatterDataPoint<Dynamic, Dynamic> {
		return {
			coord: new Point(0, 0),
			values: {x: x, y: y},
			size: 2,
			alpha: 1,
			color: 0,
			borderAlpha: 1,
			borderColor: 0,
			borderThickness: 1,
			allowed: true
		};
	}

	public function testInterpolateValuesNumeric() {
		var scatter = newInterpScatter(linear, linear);
		final hit = scatter.interpolateValues(record(1.0, 10.0), record(3.0, 20.0), 0.25);
		Assert.floatEquals(1.5, hit.x);
		Assert.floatEquals(12.5, hit.y);
		// The endpoints and the midpoint are exact.
		Assert.floatEquals(1.0, scatter.interpolateValues(record(1.0, 10.0), record(3.0, 20.0), 0).x);
		Assert.floatEquals(3.0, scatter.interpolateValues(record(1.0, 10.0), record(3.0, 20.0), 1).x);
		Assert.floatEquals(15.0, scatter.interpolateValues(record(1.0, 10.0), record(3.0, 20.0), 0.5).y);
	}

	public function testInterpolateValuesDate() {
		var scatter = newInterpScatter(date, linear);
		final d1 = new Date(2025, 0, 1, 0, 0, 0);
		final d2 = new Date(2025, 0, 11, 0, 0, 0);
		// Halfway between the two timestamps is Jan 6.
		final hit = scatter.interpolateValues(record(d1, 1.0), record(d2, 2.0), 0.5);
		Assert.equals(new Date(2025, 0, 6, 0, 0, 0).getTime(), cast(hit.x, Date).getTime());
		Assert.floatEquals(1.5, hit.y);
		// Endpoints keep their exact identity.
		Assert.equals(d1.getTime(), cast(scatter.interpolateValues(record(d1, 1.0), record(d2, 2.0), 0).x, Date).getTime());
	}

	public function testInterpolateValuesCategoric() {
		var scatter = newInterpScatter(categorical, linear);
		// Categories cannot be interpolated: the nearer record's label wins,
		// while the numeric y still interpolates.
		Assert.equals("Cat1", scatter.interpolateValues(record("Cat1", 10.0), record("Cat2", 20.0), 0.3).x);
		Assert.equals("Cat2", scatter.interpolateValues(record("Cat1", 10.0), record("Cat2", 20.0), 0.7).x);
		Assert.equals("Cat1", scatter.interpolateValues(record("Cat1", 10.0), record("Cat2", 20.0), 0.5).x);
		Assert.floatEquals(13.0, scatter.interpolateValues(record("Cat1", 10.0), record("Cat2", 20.0), 0.3).y);
	}

	public function testPiePickWedges() {
		var style:TrailStyle = {groups: ["a" => 0, "b" => 1, "c" => 2], colorPalette: [0xFF0000, 0x00FF00, 0x0000FF]};
		var pie = newPie(style, [1.0, 1.0, 2.0], ["a", "b", "c"]);
		// Slices: a 0..90deg, b 90..180deg, c 180..360deg around (50, 50), radius 50.
		var hitA = pie.pick(new Point(95, 50), 1.0);
		Assert.notNull(hitA);
		Assert.equals("a", hitA.group);
		Assert.equals(0, hitA.groupIndex);

		var hitB = pie.pick(new Point(50, 95), 1.0);
		Assert.notNull(hitB);
		Assert.equals("b", hitB.group);

		var hitC = pie.pick(new Point(5, 50), 1.0);
		Assert.notNull(hitC);
		Assert.equals("c", hitC.group);

		// Outside the pie circle -> miss.
		Assert.isNull(pie.pick(new Point(99, 99), 1.0), "Outside the radius misses");
	}

	public function testPiePickSkipsDonutHole() {
		// Same slices as above, but with a hole of half the 50 unit radius:
		// everything closer than 25 units to the center belongs to no slice.
		var style:TrailStyle = {groups: ["a" => 0, "b" => 1, "c" => 2], colorPalette: [0xFF0000, 0x00FF00, 0x0000FF], innerRadius: 0.5};
		var pie = newPie(style, [1.0, 1.0, 2.0], ["a", "b", "c"]);

		// Inside the hole -> miss, even though a slice covers that angle.
		Assert.isNull(pie.pick(new Point(60, 50), 1.0), "Inside the donut hole nothing is picked");
		Assert.isNull(pie.pick(new Point(45, 50), 1.0), "Inside the donut hole nothing is picked on any angle");

		// Exactly on the hole boundary counts as a hit, like the outer edge.
		var onHole = pie.pick(new Point(75, 50), 1.0);
		Assert.notNull(onHole, "The hole boundary still hits");
		Assert.equals("a", onHole.group);

		// Inside the ring of a slice -> normal slice hit.
		var inRing = pie.pick(new Point(85, 50), 1.0);
		Assert.notNull(inRing, "The ring is pickable");
		Assert.equals("a", inRing.group);

		var onLeft = pie.pick(new Point(5, 50), 1.0);
		Assert.notNull(onLeft, "The ring is pickable on every angle");
		Assert.equals("c", onLeft.group);

		// The anchor of a donut slice sits in the ring, not in the hole.
		Assert.isTrue(inRing.corePoint != null && inRing.corePoint.x > 75, "Slice anchors stay on the ring side of the hole");
	}
}