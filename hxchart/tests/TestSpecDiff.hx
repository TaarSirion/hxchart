// Haxe unit tests for the coarse spec diff (SpecDiff).
package hxchart.tests;

import hxchart.core.chart.Invalidation;
import hxchart.core.chart.InvalidationTools;
import hxchart.core.spec.ChartSpec;
import hxchart.core.spec.NormalizedChart;
import hxchart.core.spec.SpecDiff;
import hxchart.core.spec.SpecTools;
import hxchart.core.spec.TrailSpec;
import hxchart.core.trails.TrailTypes;
import hxchart.core.styling.TrailStyle;
import hxchart.core.data.DataLayer.TrailData;
import utest.Assert;

class TestSpecDiff extends utest.Test {
	static function normalize<Tx, Ty>(spec:ChartSpec<Tx, Ty>):NormalizedChart<Tx, Ty> {
		return SpecTools.normalize(spec, n -> [for (i in 0...n) 0x10000 + i]);
	}

	public function testIdenticalSpecKeepsTrailsUntouched() {
		var spec:ChartSpec<Float, Float> = {
			trails: [{type: TrailTypes.scatter, data: {x: [1.0, 2.0], y: [1.0, 2.0]}, style: {colorPalette: [0xFF0000]}}]
		};
		var oldNorm = normalize(spec);
		var newNorm = normalize(spec);
		var result = SpecDiff.diff(oldNorm, newNorm);
		Assert.equals(1, result.trailFlags.length);
		Assert.isFalse(result.trailFlags[0].any(), "Reused data/style objects keep the trail untouched");
		Assert.isFalse(result.legend, "Legend stays untouched when groups and palette are unchanged");
		Assert.equals(0, result.removed.length);
	}

	public function testStyleOnlyUpdate() {
		var data:TrailData<Float, Float> = {x: [1.0, 2.0], y: [1.0, 2.0]};
		var specA:ChartSpec<Float, Float> = {trails: [{type: TrailTypes.scatter, data: data, style: {colorPalette: [0xFF0000]}}]};
		// Fresh style object, but same palette values.
		var specB:ChartSpec<Float, Float> = {trails: [{type: TrailTypes.scatter, data: data, style: {colorPalette: [0xFF0000]}}]};
		var result = SpecDiff.diff(normalize(specA), normalize(specB));
		var flags = result.trailFlags[0];
		Assert.isTrue(flags.style, "A replaced style object marks Style");
		Assert.isFalse(flags.data, "Reused data does not mark Data");
		Assert.isFalse(InvalidationTools.needsPosition(flags), "Style-only updates skip positioning");
		Assert.isTrue(InvalidationTools.needsData(flags), "Style-only updates re-run setData");
		Assert.isFalse(result.legend, "Same palette values leave the legend alone");
	}

	public function testDataOnlyUpdate() {
		var style = ({colorPalette: [0xFF0000]}: TrailStyle);
		var specA:ChartSpec<Float, Float> = {trails: [{type: TrailTypes.scatter, data: {x: [1.0], y: [1.0]}, style: style}]};
		var specB:ChartSpec<Float, Float> = {trails: [{type: TrailTypes.scatter, data: {x: [2.0], y: [2.0]}, style: style}]};
		var result = SpecDiff.diff(normalize(specA), normalize(specB));
		var flags = result.trailFlags[0];
		Assert.isTrue(flags.data, "A replaced data object marks Data");
		Assert.isFalse(flags.style, "Reused style does not mark Style");
		Assert.isTrue(InvalidationTools.needsPosition(flags), "Data updates reposition");
	}

	public function testAddedTrailIsFlaggedForBuild() {
		var trailSpec:TrailSpec<Float, Float> = {type: TrailTypes.scatter, data: ({x: [1.0], y: [1.0]}: TrailData<Float, Float>)};
		var specA:ChartSpec<Float, Float> = {trails: [trailSpec]};
		var specB:ChartSpec<Float, Float> = {trails: [trailSpec, {type: TrailTypes.line, data: {x: [2.0], y: [2.0]}}]};
		var result = SpecDiff.diff(normalize(specA), normalize(specB));
		Assert.notNull(result.trailFlags[0], "First trail kept");
		Assert.isNull(result.trailFlags[1], "New trail flagged for build");
		Assert.equals(0, result.removed.length);
	}

	public function testRemovedTrail() {
		var trailSpec:TrailSpec<Float, Float> = {type: TrailTypes.scatter, data: ({x: [1.0], y: [1.0]}: TrailData<Float, Float>)};
		var specA:ChartSpec<Float, Float> = {trails: [trailSpec, {type: TrailTypes.line, data: {x: [2.0], y: [2.0]}}]};
		var specB:ChartSpec<Float, Float> = {trails: [trailSpec]};
		var result = SpecDiff.diff(normalize(specA), normalize(specB));
		Assert.equals(1, result.removed.length, "The dropped trail is listed for destruction");
		Assert.equals(1, result.removed[0]);
	}

	public function testTypeChangeCountsAsRebuild() {
		var specA:ChartSpec<Float, Float> = {trails: [{type: TrailTypes.scatter, data: {x: [1.0], y: [1.0]}}]};
		var specB:ChartSpec<Float, Float> = {trails: [{type: TrailTypes.line, data: {x: [1.0], y: [1.0]}}]};
		var result = SpecDiff.diff(normalize(specA), normalize(specB));
		Assert.isNull(result.trailFlags[0], "Type change must rebuild the trail");
		Assert.equals(1, result.removed.length);
		Assert.equals(0, result.removed[0]);
	}

	public function testLegendFlagWhenGroupsChange() {
		var specA:ChartSpec<Float, Float> = {
			trails: [{type: TrailTypes.scatter, data: {x: [1.0, 2.0], y: [1.0, 2.0], groups: ["G1", "G1"]}}]
		};
		var specB:ChartSpec<Float, Float> = {
			trails: [{type: TrailTypes.scatter, data: {x: [1.0, 2.0], y: [1.0, 2.0], groups: ["G1", "G2"]}}]
		};
		var result = SpecDiff.diff(normalize(specA), normalize(specB));
		Assert.isTrue(result.legend, "A new group rebuilds the legend");
	}
}