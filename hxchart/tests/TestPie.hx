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
import hxchart.core.utils.Point;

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

	// *******************************************************************
	// Donut (inner radius)
	// *******************************************************************

	/** Distance of a point from the pie center of the default 0..100 core space. */
	static function centerDistance(p:Point):Float {
		final dx = p.x - 50.0;
		final dy = p.y - 50.0;
		return Math.sqrt(dx * dx + dy * dy);
	}

	/**
	 * Without `innerRadius` nothing about a pie may change: no hole, no inner
	 * arc, and the slice anchor stays at half the radius.
	 */
	public function testNoInnerRadiusIsAPlainPie() {
		var style:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00, 0x0000FF]};
		var pie = newPie(style, [1.0, 2.0, 3.0], ["a", "b", "c"]);
		Assert.floatEquals(0.0, pie.innerRadius, "An absent innerRadius means a plain pie");
		for (group in pie.dataByGroup) {
			for (slice in group) {
				Assert.equals(0, slice.innerSegments.length, "A plain pie has no inner arc");
			}
		}
		// Slice 'a' spans 0..60deg; its anchor sits at half of the 50 unit radius.
		Assert.floatEquals(25.0, centerDistance(pie.sliceAnchor(0, 0)), 0.001, "Plain pie anchor stays at half radius");
	}

	public function testInnerRadiusResolvesFromStyle() {
		var style:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00, 0x0000FF], innerRadius: 0.5};
		var pie = newPie(style, [1.0, 2.0, 3.0], ["a", "b", "c"]);
		Assert.floatEquals(0.5, pie.innerRadius, "The style value is resolved as is");
		final slice = pie.dataByGroup[0][0];
		Assert.equals(slice.segments.length, slice.innerSegments.length, "Inner and outer arc split into the same segments");
		// Slice 'a' starts at 0deg: the inner arc starts on the hole boundary at (75, 50).
		Assert.floatEquals(75.0, slice.innerSegments[0].anchor1.x, 0.001, "Hole radius is half the outer radius");
		Assert.floatEquals(50.0, slice.innerSegments[0].anchor1.y, 0.001, "Hole arc starts on the x axis");
		Assert.floatEquals(25.0, centerDistance(slice.innerSegments[0].anchor1), 0.001, "Hole radius in core units");
		Assert.floatEquals(50.0, centerDistance(slice.segments[0].anchor1), 0.001, "Outer radius is unchanged by the hole");
	}

	public function testSliceAnchorMovesToRingMiddle() {
		var style:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00, 0x0000FF], innerRadius: 0.5};
		var pie = newPie(style, [1.0, 2.0, 3.0], ["a", "b", "c"]);
		// Hole 25, outer 50 -> the anchor sits in the middle of the ring at 37.5.
		Assert.floatEquals(37.5, centerDistance(pie.sliceAnchor(0, 0)), 0.001, "Donut anchor sits inside the ring");
	}

	public function testInnerRadiusIsClamped() {
		var tooLarge:TrailStyle = {colorPalette: [0xFF0000], innerRadius: 2.0};
		Assert.floatEquals(Pie.MAX_INNER_RADIUS, newPie(tooLarge, [1.0], ["a"]).innerRadius, "Values above the maximum are clamped");

		var negative:TrailStyle = {colorPalette: [0xFF0000], innerRadius: -0.5};
		Assert.floatEquals(0.0, newPie(negative, [1.0], ["a"]).innerRadius, "Negative values mean a plain pie");

		var notANumber:TrailStyle = {colorPalette: [0xFF0000], innerRadius: Math.NaN};
		Assert.floatEquals(0.0, newPie(notANumber, [1.0], ["a"]).innerRadius, "NaN means a plain pie");
	}

	public function testInnerRadiusRefreshesWithoutRepositioning() {
		var style:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00]};
		var pie = newPie(style, [1.0, 1.0], ["a", "b"]);
		Assert.notNull(pie.pick(new Point(51, 50), 1.0), "A plain pie is pickable at its center");
		// A style-only update re-runs setData but not positionData (see
		// InvalidationTools.needsPosition), so styling has to land without a
		// positioning pass: the renderer reads the resolved fraction and the
		// hit tester rejects the hole straight away.
		var donutStyle:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00], innerRadius: 0.25};
		pie.setData({x: [1.0, 1.0], y: ["a", "b"]}, donutStyle);
		Assert.floatEquals(0.25, pie.innerRadius, "Styling refreshes the hole fraction");
		Assert.isNull(pie.pick(new Point(51, 50), 1.0), "Styling refreshes the hole without a positioning pass");
		final slice = pie.dataByGroup[0][0];
		Assert.isTrue(slice.innerSegments.length > 0, "Styling refreshes the inner arc");
		Assert.equals(slice.segments.length, slice.innerSegments.length, "Inner and outer arc split into the same segments");
		Assert.floatEquals(12.5, centerDistance(slice.innerSegments[0].anchor1), 0.001, "Refreshed hole radius in core units");
	}

	/**
	 * Slice angles depend on the data proportions only, so a data-only pass
	 * (no positioning) must already produce drawable angles and arc geometry —
	 * otherwise every style-only update would blank the pie in the renderer.
	 */
	public function testAnglesSurviveADataOnlyPass() {
		var style:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00, 0x0000FF]};
		var pie = newPie(style, [1.0, 1.0, 2.0], ["a", "b", "c"]);
		var restyled:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00, 0x0000FF], alpha: Global(0.5), innerRadius: 0.5};
		pie.setData({x: [1.0, 1.0, 2.0], y: ["a", "b", "c"]}, restyled);
		Assert.floatEquals(0.0, pie.dataByGroup[0][0].startAngle, "Sweeps are recomputed by setData");
		Assert.floatEquals(360.0, pie.dataByGroup[2][0].endAngle, "A full circle of angles after a data-only pass");
		Assert.equals(1, pie.dataByGroup[0][0].segments.length, "Arc geometry is rebuilt from the stored radii");
	}

	/** One slice covering the whole circle: outer and inner arc each split in four. */
	public function testFullCircleDonut() {
		var style:TrailStyle = {colorPalette: [0xFF0000], innerRadius: 0.5};
		var pie = newPie(style, [1.0], ["a"]);
		final slice = pie.dataByGroup[0][0];
		Assert.floatEquals(360.0, slice.endAngle, "A single slice sweeps the whole circle");
		Assert.equals(4, slice.segments.length, "A full outer circle is four arc segments");
		Assert.equals(4, slice.innerSegments.length, "A full hole circle is four arc segments");
		Assert.floatEquals(25.0, centerDistance(slice.innerSegments[0].anchor1), 0.001, "The hole keeps its radius");
	}

	/** A zero-value slice draws nothing; the hole must not shift or crash. */
	public function testZeroValueSliceInADonut() {
		var style:TrailStyle = {colorPalette: [0xFF0000, 0x00FF00], innerRadius: 0.5};
		var pie = newPie(style, [1.0, 0.0], ["a", "b"]);
		Assert.equals(2, pie.dataByGroup.length, "Both labels stay their own group");
		final empty = pie.dataByGroup[1][0];
		Assert.equals(0, empty.segments.length, "A zero-value slice has no outer arc");
		Assert.equals(0, empty.innerSegments.length, "A zero-value slice has no inner arc");
		Assert.floatEquals(25.0, centerDistance(pie.dataByGroup[0][0].innerSegments[0].anchor1), 0.001, "The drawn slice keeps its hole");
	}
}