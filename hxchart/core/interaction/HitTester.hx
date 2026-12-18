package hxchart.core.interaction;

import hxchart.core.interaction.PickResult;
import hxchart.core.utils.Point;

/**
 * Renderer-agnostic hit testing. Implementations answer "which element of this
 * trail is at (or nearest to) this core-space point?" in core coordinates, so
 * the behavior is testable headless and backends only convert coordinates.
 */
interface HitTester<Tx, Ty> {
	/**
	 * @param corePoint The query point in core coordinates.
	 * @param corePerPixel Core units per screen pixel; used to scale
	 *   pixel-based thresholds (e.g. scatter point radii) into core space.
	 * @return The picked element, or null when nothing is hit.
	 */
	public function pick(corePoint:Point, corePerPixel:Float):Null<PickResult<Tx, Ty>>;
}