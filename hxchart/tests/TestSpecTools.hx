// Haxe unit tests for ChartSpec normalization (SpecTools).
package hxchart.tests;

import hxchart.core.spec.ChartSpec;
import hxchart.core.spec.NormalizedChart;
import hxchart.core.spec.SpecTools;
import hxchart.core.spec.InteractionSpec;
import hxchart.core.axis.AxisTypes;
import hxchart.core.events.EventLayer.EventInfo;
import hxchart.core.trails.TrailTypes;
import hxchart.core.styling.StyleValue;
import hxchart.core.styling.PositionOptions.PositionOption;
import hxchart.core.data.DataLayer.TrailData;
import haxe.Exception;
import utest.Assert;

class TestSpecTools extends utest.Test {
	static function defaultColors(n:Int):Array<Int> {
		return [for (i in 0...n) 0x10000 + i];
	}

	public function testAxisInference() {
		var spec:ChartSpec<Float, String> = {
			traces: [{type: scatter, data: {x: [1.0, 2.0], y: ["a", "b"]}}]
		};
		var normalized = SpecTools.normalize(spec);
		var trail = normalized.trails[0];
		Assert.equals(linear, trail.axisInfo[0].type, "Float x values infer a linear axis");
		Assert.equals(categorical, trail.axisInfo[1].type, "String y values infer a categorical axis");
		Assert.equals("x", trail.axisInfo[0].id, "Default axis pair is 'x'/'y'");
		Assert.equals("y", trail.axisInfo[1].id, "Default axis pair is 'x'/'y'");
		Assert.equals(0, trail.axisInfo[0].rotation, "First axis defaults to rotation 0");
		Assert.equals(90, trail.axisInfo[1].rotation, "Second axis defaults to rotation 90");
		Assert.notNull(trail.axisInfo[0].tickInfo, "Tick info is generated during normalization");
	}

	public function testDateAxisInference() {
		var dates = [new Date(2025, 0, 1, 0, 0, 0), new Date(2025, 0, 2, 0, 0, 0)];
		var spec:ChartSpec<Date, Float> = {
			traces: [{type: line, data: {x: dates, y: [1.0, 2.0]}}]
		};
		var trail = SpecTools.normalize(spec).trails[0];
		Assert.equals(date, trail.axisInfo[0].type, "Date values infer a date axis");
	}

	public function testGridlinesOption() {
		// Unset means shown (the renderer treats null as on); an explicit
		// `false` is carried onto the AxisInfo.
		var spec:ChartSpec<Float, Float> = {
			axes: [{id: "x"}, {id: "y", gridlines: false}],
			traces: [{type: line, data: {x: [1.0, 2.0], y: [1.0, 2.0]}}]
		};
		var trail = SpecTools.normalize(spec).trails[0];
		Assert.isNull(trail.axisInfo[0].gridlines, "Gridlines default to shown (null)");
		Assert.isFalse(trail.axisInfo[1].gridlines, "gridlines: false is carried onto the axis");
	}

	public function testExplicitAxesAreShared() {
		var d1 = new Date(2025, 0, 1, 0, 0, 0);
		var d2 = new Date(2025, 0, 2, 0, 0, 0);
		var spec:ChartSpec<Date, Float> = {
			axes: [{id: "time", type: date}, {id: "value", type: linear, rotation: 90}],
			traces: [
				{type: line, axisIds: ["time", "value"], data: {x: [d1, d2], y: [1.0, 2.0]}},
				{type: scatter, axisIds: ["time", "value"], data: {x: [d1, d2], y: [3.0, 4.0]}}
			]
		};
		var normalized = SpecTools.normalize(spec);
		Assert.equals("time", normalized.trails[0].axisInfo[0].id);
		Assert.equals("value", normalized.trails[0].axisInfo[1].id);
		Assert.equals(normalized.trails[0].axisInfo[0], normalized.trails[1].axisInfo[0], "Traces sharing axisIds share the same AxisInfo instance");
	}

	public function testDefaultStyleFilling() {
		var spec:ChartSpec<Float, Float> = {
			traces: [{type: scatter, data: {x: [1.0], y: [1.0]}}]
		};
		var trail = SpecTools.normalize(spec).trails[0];
		Assert.equals("trace_0", trail.id, "Trace ids default to trace_<index>");
		switch (trail.style.alpha) {
			case Global(value):
				Assert.floatEquals(1.0, value, "alpha defaults to Global(1)");
			case _:
				Assert.fail("alpha should default to Global(1)");
		}
		switch (trail.style.size) {
			case Global(value):
				Assert.floatEquals(2.0, value, "size defaults to Global(2)");
			case _:
				Assert.fail("size should default to Global(2)");
		}
		Assert.equals(PositionOption.stacked, trail.style.positionOption);
		Assert.notNull(trail.style.borderStyle);
		Assert.floatEquals(0.5, trail.style.fillAlpha, "fillAlpha defaults to 0.5");
		Assert.isNull(trail.style.markers, "markers default to off");
	}

	public function testGroupRegistryAndPalette() {
		var spec:ChartSpec<Float, Float> = {
			traces: [{
				type: scatter,
				data: {x: [1.0, 2.0, 3.0], y: [1.0, 2.0, 3.0], groups: ["G1", "G2", "G1"]}
			}]
		};
		var normalized = SpecTools.normalize(spec, defaultColors);
		Assert.equals(2, Lambda.count(normalized.groups), "Two distinct groups registered");
		Assert.equals(0, normalized.groups.get("G1"));
		Assert.equals(1, normalized.groups.get("G2"));
		Assert.equals(2, normalized.groupNames.length, "Ordered group list matches the registry");
		Assert.equals("G1", normalized.groupNames[0], "Groups are ordered by registry index");
		Assert.equals("G2", normalized.groupNames[1], "Groups are ordered by registry index");
		Assert.equals(2, normalized.palette.length, "Palette padded to group count");
		Assert.equals(normalized.groups, normalized.trails[0].style.groups, "Registry is assigned to the trail style");
		Assert.equals(normalized.palette, normalized.trails[0].style.colorPalette, "Shared palette is assigned to trails without an explicit one");
	}

	public function testPieGroupsArePerSlice() {
		var spec:ChartSpec<Float, String> = {
			traces: [{type: pie, data: {x: [1.0, 1.0, 1.0], y: ["a", "b", "c"]}}]
		};
		var normalized = SpecTools.normalize(spec, defaultColors);
		Assert.equals(3, Lambda.count(normalized.groups), "One group per slice");
		Assert.equals(3, normalized.palette.length, "One palette color per slice");
		Assert.equals(0x10000, normalized.palette[0], "Palette starts with the provider's first color");
	}

	public function testUserPaletteIsKept() {
		var spec:ChartSpec<Float, String> = {
			traces: [{
				type: pie,
				data: {x: [1.0, 1.0, 1.0], y: ["a", "b", "c"]},
				style: {colorPalette: [0x0000ff, 0xff0000, 0x00ff00]}
			}]
		};
		var normalized = SpecTools.normalize(spec, defaultColors);
		Assert.equals(0x0000ff, normalized.trails[0].style.colorPalette[0], "User palette wins over defaults");
		Assert.equals(0x0000ff, normalized.palette[0], "User palette feeds the chart-wide palette");
	}

	public function testInteractionsDefaultToTooltip() {
		var spec:ChartSpec<Float, Float> = {
			traces: [{type: scatter, data: {x: [1.0], y: [1.0]}}]
		};
		var normalized = SpecTools.normalize(spec);
		Assert.equals(1, normalized.interactions.length);
		Assert.equals(Tooltip, normalized.interactions[0]);

		var explicit:ChartSpec<Float, Float> = {
			traces: [{type: scatter, data: {x: [1.0], y: [1.0]}}],
			interactions: [Tooltip, Zoom(null), LegendToggle]
		};
		Assert.equals(3, SpecTools.normalize(explicit).interactions.length);
	}

	public function testZoomAxisValidation() {
		var spec:ChartSpec<Float, Float> = {
			axes: [{id: "time"}, {id: "value"}],
			traces: [{type: line, axisIds: ["time", "value"], data: {x: [1.0, 2.0], y: [1.0, 2.0]}}],
			interactions: [Zoom(["nope"])]
		};
		Assert.raises(() -> SpecTools.normalize(spec), Exception, "Zoom on an unknown axis must throw");
	}

	public function testEventsPropagateToTrailInfo() {
		final events:EventInfo = {onHover: ev -> ev};
		var spec:ChartSpec<Float, Float> = {
			traces: [{type: scatter, data: {x: [1.0], y: [1.0]}, events: events}]
		};
		final trail = SpecTools.normalize(spec).trails[0];
		Assert.equals(events, trail.events, "Trace events are carried into the normalized trail info");
		Assert.equals(events.onHover, trail.events.onHover, "The onHover hook is the same instance");
	}

	public function testEventsDefaultToNull() {
		var spec:ChartSpec<Float, Float> = {
			traces: [{type: scatter, data: {x: [1.0], y: [1.0]}}]
		};
		final trail = SpecTools.normalize(spec).trails[0];
		Assert.isNull(trail.events, "Traces without events normalize to a null events field");
	}

	public function testInvalidSpecsThrow() {
		Assert.raises(() -> SpecTools.normalize(({traces: []}: ChartSpec<Float, Float>)), Exception);
		Assert.raises(() -> SpecTools.normalize(({traces: [{type: scatter, data: {x: [1.0], y: [1.0]}, id: "a"}, {type: line, data: {x: [1.0], y: [1.0]}, id: "a"}]}: ChartSpec<Float, Float>)),
			Exception, null, "Duplicate trace ids throw");
		Assert.raises(() -> SpecTools.normalize(({traces: [{type: scatter, axisIds: ["time", "value"], data: {x: [1.0], y: [1.0]}}]}: ChartSpec<Float, Float>)), Exception,
			null, "Unknown axis ids throw");
		Assert.raises(() -> SpecTools.normalize(({traces: [{type: scatter, axisIds: ["x"], data: {x: [1.0], y: [1.0]}}]}: ChartSpec<Float, Float>)), Exception,
			null, "axisIds must reference exactly 2 axes");
		Assert.raises(() -> SpecTools.normalize(({traces: [{type: bar, data: {x: [1.0, 2.0], y: ["a"]}}]}: ChartSpec<Float, String>)), Exception,
			null, "Mismatched x/y lengths throw during validation");
	}

	public function testDuplicateAxisIdsThrow() {
		var spec:ChartSpec<Float, Float> = {
			axes: [{id: "x"}, {id: "x"}],
			traces: [{type: scatter, data: {x: [1.0], y: [1.0]}}]
		};
		Assert.raises(() -> SpecTools.normalize(spec), Exception);
	}
}