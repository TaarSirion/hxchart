package hxchart.core.spec;

import hxchart.core.chart.Invalidation;
import hxchart.core.trails.TrailInfo;

/**
 * Coarse, reference-based diff between two normalized specs. It decides which
 * invalidation layers an `update()` has to mark per trail — it does not do
 * path-level diffing (that is Phase 5):
 *
 * - data and style are compared by reference: reusing the same `TrailData` /
 *   `TrailStyle` objects keeps a trail untouched, replacing them marks the
 *   respective layer. In-place mutation of a reused object is not detected.
 * - structural changes (type, axis ids/types) count as remove + add.
 * - the legend layer is flagged when the ordered group list or the palette
 *   changed (compared by value, so regenerated default palettes do not
 *   trigger rebuilds).
 */
class SpecDiff {
	/**
	 * Diffs two normalized specs (index-matched, see class doc).
	 *
	 * @return `trailFlags` is aligned with the NEW trail list: `null` means the
	 *   trail is new and needs a full build; an `Invalidation` means the trail
	 *   is kept and tells which layers changed (an empty set means "kept,
	 *   nothing changed"). `removed` lists indices into the OLD trail list
	 *   whose renderers must be destroyed. `legend` flags a legend rebuild.
	 */
	public static function diff<Tx, Ty>(oldNorm:NormalizedChart<Tx, Ty>, newNorm:NormalizedChart<Tx, Ty>):{
		trailFlags:Array<Null<Invalidation>>,
		removed:Array<Int>,
		legend:Bool
	} {
		final trailFlags:Array<Null<Invalidation>> = [];
		final removed:Array<Int> = [];

		for (i in 0...newNorm.trails.length) {
			final newTrail = newNorm.trails[i];
			final oldTrail = i < oldNorm.trails.length ? oldNorm.trails[i] : null;
			if (oldTrail == null) {
				trailFlags.push(null);
				continue;
			}
			if (!sameStructure(oldTrail, newTrail)) {
				removed.push(i);
				trailFlags.push(null);
				continue;
			}
			final flags = new Invalidation();
			if (oldTrail.data != newTrail.data) {
				flags.mark(Data);
			}
			if (oldTrail.style != newTrail.style) {
				flags.mark(Style);
			}
			trailFlags.push(flags);
		}
		for (i in newNorm.trails.length...oldNorm.trails.length) {
			removed.push(i);
		}

		final legend = !sameValues(oldNorm.groupNames, newNorm.groupNames) || !sameInts(oldNorm.palette, newNorm.palette);
		return {trailFlags: trailFlags, removed: removed, legend: legend};
	}

	/** True when type, axis ids and axis types still match (safe to keep the renderer). */
	static function sameStructure(oldTrail:TrailInfo<Dynamic, Dynamic>, newTrail:TrailInfo<Dynamic, Dynamic>):Bool {
		return oldTrail.type == newTrail.type
			&& oldTrail.axisInfo[0].id == newTrail.axisInfo[0].id
			&& oldTrail.axisInfo[1].id == newTrail.axisInfo[1].id
			&& oldTrail.axisInfo[0].type == newTrail.axisInfo[0].type
			&& oldTrail.axisInfo[1].type == newTrail.axisInfo[1].type;
	}

	static function sameValues(a:Array<String>, b:Array<String>):Bool {
		if (a == null || b == null) {
			return a == b;
		}
		if (a.length != b.length) {
			return false;
		}
		for (i in 0...a.length) {
			if (a[i] != b[i]) {
				return false;
			}
		}
		return true;
	}

	static function sameInts(a:Array<Int>, b:Array<Int>):Bool {
		if (a == null || b == null) {
			return a == b;
		}
		if (a.length != b.length) {
			return false;
		}
		for (i in 0...a.length) {
			if (a[i] != b[i]) {
				return false;
			}
		}
		return true;
	}
}