// Haxe unit tests for Pie charts: per-slice grouping, coloring and styling.
package hxchart.tests;

import hxchart.core.trails.TrailTypes;
import utest.Assert;
import hxchart.core.trails.Pie;
import hxchart.core.trails.TrailInfo;
import hxchart.core.coordinates.CoordinateSystem;
import hxchart.core.styling.TrailStyle;
import hxchart.core.data.DataLayer.TrailData;
import hxchart.core.axis.AxisInfo;
import hxchart.core.styling.StyleValue;

class TestPie extends utest.Test {
	/**
	 * Creates a pie: X linear (Float) holds the slice values, Y categorical (String) labels the slices.
	 * Without `groups`, the data defaults to the single implicit group "1".
	 */
	static function newPie(style:TrailStyle, xData:Array<Float>, yData:Array<String>, ?groups:Array<String>):Pie<Float, String> {
		var xAxisInfo:AxisInfo = {type: linear, rotation: 0, id: "xaxis"};
		var yAxisInfo:AxisInfo = {type: categorical, rotation: 90, id: "yaxis"};
		var trailInfo:TrailInfo<Float, String> = {
			data: {x: xData, y: yData, groups: groups},
			axisInfo: [xAxisInfo, yAxisInfo],
			type: TrailTypes.pie,
			style: style
		};
		var pie = new Pie(trailInfo, new CoordinateSystem());
		pie.validateChart();
		return pie;
	}

	public function testEffectiveGroupsPerSlice() {
		var groups = Pie.effectiveGroups(({x: [1.0, 2.0, 3.0], y: ["a", "b", "c"]}: TrailData<Float, String>));
		Assert.equals(3, groups.length, "Every slice label should become a group");
		Assert.equals("a", groups[0]);
		Assert.equals("b", groups[1]);
		Assert.equals("c", groups[2]);
	}

	public function testEffectiveGroupsKeepsMultipleGroups() {
		var groups = Pie.effectiveGroups(({x: [1.0, 2.0, 1.5], y: ["a", "a", "b"], groups: ["G1", "G1", "G2"]}: TrailData<Float, String>));
		Assert.equals(3, groups.length, "Explicit multi-group data should be kept as-is");
		Assert.equals("G1", groups[0]);
		Assert.equals("G2", groups[2]);
	}

	public function testEffectiveGroupsMergesDuplicateLabels() {
		var groups = Pie.effectiveGroups(({x: [1.0, 2.0, 1.5], y: ["a", "b", "a"]}: TrailData<Float, String>));
		Assert.equals(3, groups.length, "One group per data point");
		Assert.equals("a", groups[0]);
		Assert.equals("a", groups[2], "Duplicate labels share a group");
	}

	public function testColorsPerSliceWithoutGroups() {
		var style:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00, 0x0000FF]};
		var pie = newPie(style, [1.0, 2.0, 3.0], ["a", "b", "c"]);
		Assert.equals(3, pie.dataByGroup.length, "Every slice label should be its own group");
		Assert.equals(0xFF0000, pie.dataByGroup[0][0].color, "Slice 'a' should use the first palette color");
		Assert.equals(0x00FF00, pie.dataByGroup[1][0].color, "Slice 'b' should use the second palette color");
		Assert.equals(0x0000FF, pie.dataByGroup[2][0].color, "Slice 'c' should use the third palette color");
	}

	public function testColorsPerGroupWithGroups() {
		var style:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00]};
		var pie = newPie(style, [1.0, 2.0, 1.5], ["a", "a", "b"], ["Group1", "Group1", "Group2"]);
		Assert.equals(2, pie.dataByGroup.length, "Pie should have 2 data groups");
		Assert.equals(0xFF0000, pie.dataByGroup[0][0].color, "Group1 slices should use the group color");
		Assert.equals(0xFF0000, pie.dataByGroup[0][1].color, "Group1 slices should use the group color");
		Assert.equals(0x00FF00, pie.dataByGroup[1][0].color, "Group2 slices should use the group color");
	}

	public function testDuplicateLabelsShareGroupAndColor() {
		var style:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00, 0x0000FF]};
		var pie = newPie(style, [1.0, 2.0, 1.5], ["a", "b", "a"]);
		Assert.equals(2, pie.dataByGroup.length, "Duplicate labels should merge into one group");
		Assert.equals(2, pie.dataByGroup[0].length, "Group 'a' should hold both 'a' slices");
		Assert.equals(0xFF0000, pie.dataByGroup[0][0].color, "Slices with the same label share a color");
		Assert.equals(0xFF0000, pie.dataByGroup[0][1].color, "Slices with the same label share a color");
		Assert.equals(0x00FF00, pie.dataByGroup[1][0].color, "Slice 'b' should use the second palette color");
	}

	public function testSliceAnglesFollowGroupOrder() {
		var style:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00, 0x0000FF]};
		var pie = newPie(style, [1.0, 1.0, 2.0], ["a", "b", "c"]);
		// Values 1, 1, 2 of sum 4 -> sweeps of 90, 90 and 180 degrees.
		Assert.floatEquals(0.0, pie.dataByGroup[0][0].startAngle);
		Assert.floatEquals(90.0, pie.dataByGroup[0][0].endAngle);
		Assert.floatEquals(90.0, pie.dataByGroup[1][0].startAngle);
		Assert.floatEquals(180.0, pie.dataByGroup[1][0].endAngle);
		Assert.floatEquals(180.0, pie.dataByGroup[2][0].startAngle);
		Assert.floatEquals(360.0, pie.dataByGroup[2][0].endAngle);
	}

	public function testAlphaGlobal() {
		var style:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00], alpha: Global(0.5)};
		var pie = newPie(style, [1.0, 2.0], ["a", "b"]);
		Assert.floatEquals(0.5, pie.dataByGroup[0][0].alpha);
		Assert.floatEquals(0.5, pie.dataByGroup[1][0].alpha);
	}

	public function testAlphaPerPoint() {
		var style:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00], alpha: PerPoint([0.2, 0.8])};
		var pie = newPie(style, [1.0, 2.0], ["a", "b"]);
		Assert.floatEquals(0.2, pie.dataByGroup[0][0].alpha);
		Assert.floatEquals(0.8, pie.dataByGroup[1][0].alpha);
	}

	public function testAlphaPerGroup() {
		var style:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00], alpha: PerGroup([0.2, 0.8])};
		var pie = newPie(style, [1.0, 2.0, 1.5], ["a", "a", "b"], ["Group1", "Group1", "Group2"]);
		Assert.floatEquals(0.2, pie.dataByGroup[0][0].alpha);
		Assert.floatEquals(0.2, pie.dataByGroup[0][1].alpha);
		Assert.floatEquals(0.8, pie.dataByGroup[1][0].alpha);
	}

	public function testBorderStyle() {
		var style:TrailStyle = {
			colorPalette: [0xFF0000, 0x00FF00, 0x0000FF],
			borderStyle: {
				color: Global(0xABCDEF),
				alpha: Global(0.25),
				thickness: Global(2.5)
			}
		};
		var pie = newPie(style, [1.0, 2.0, 3.0], ["a", "b", "c"]);
		for (group in pie.dataByGroup) {
			for (slice in group) {
				Assert.equals(0xABCDEF, slice.borderColor, "Border color should be applied globally");
				Assert.floatEquals(0.25, slice.borderAlpha, "Border alpha should be applied globally");
				Assert.floatEquals(2.5, slice.borderThickness, "Border thickness should be applied globally");
			}
		}
	}

	public function testBorderPerPoint() {
		var style:TrailStyle = {
			colorPalette: [0xFF0000, 0x00FF00],
			borderStyle: {
				color: PerPoint([0x111111, 0x222222]),
				alpha: PerPoint([0.1, 0.9]),
				thickness: PerPoint([1.0, 3.0])
			}
		};
		var pie = newPie(style, [1.0, 2.0], ["a", "b"]);
		Assert.equals(0x111111, pie.dataByGroup[0][0].borderColor);
		Assert.equals(0x222222, pie.dataByGroup[1][0].borderColor);
		Assert.floatEquals(0.1, pie.dataByGroup[0][0].borderAlpha);
		Assert.floatEquals(0.9, pie.dataByGroup[1][0].borderAlpha);
		Assert.floatEquals(1.0, pie.dataByGroup[0][0].borderThickness);
		Assert.floatEquals(3.0, pie.dataByGroup[1][0].borderThickness);
	}

	public function testBorderPerGroup() {
		var style:TrailStyle = {
			colorPalette: [0xFF0000, 0x00FF00],
			borderStyle: {
				color: PerGroup([0x111111, 0x222222]),
				thickness: PerGroup([1.0, 3.0])
			}
		};
		var pie = newPie(style, [1.0, 2.0, 1.5], ["a", "a", "b"], ["Group1", "Group1", "Group2"]);
		Assert.equals(0x111111, pie.dataByGroup[0][0].borderColor);
		Assert.equals(0x222222, pie.dataByGroup[1][0].borderColor);
		Assert.floatEquals(1.0, pie.dataByGroup[0][0].borderThickness);
		Assert.floatEquals(3.0, pie.dataByGroup[1][0].borderThickness);
	}
}