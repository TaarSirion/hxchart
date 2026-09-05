package hxchart.core.spec;

import hxchart.core.trails.TrailInfo;

/**
 * The internal compile target of a normalized spec. Everything downstream
 * (haxeui `Chart`, trail renderers) consumes this, not the spec itself.
 */
@:structInit class NormalizedChart<Tx, Ty> {
	public var trails:Array<TrailInfo<Tx, Ty>>;
	/** Group registry across all traces, in order of first appearance. */
	public var groups:Map<String, Int>;
	/**
	 * Group names ordered by registry index, aligned with `palette`. Use this
	 * for anything that indexes into the palette — `Map` iteration order is
	 * not guaranteed to match registry indices.
	 */
	public var groupNames:Array<String>;
	/** Chart-wide palette (user palettes + defaults), aligned with `groups`. */
	public var palette:Array<Int>;
	public var layout:Null<LayoutSpec>;
	public var interactions:Array<InteractionSpec>;
}