package hxchart.core.geo;

import haxe.Exception;
import haxe.Json;
import hxchart.core.data.DataLayer.TrailData;
import hxchart.core.spec.TraceSpec;
import hxchart.core.styling.TrailStyle;
import hxchart.core.trails.TrailTypes;

/**
 * One geometry part of a GeoJSON feature: a polygon ring, or one line of a
 * multi-line geometry.
 */
typedef GeoJsonPart = {
	/** Index of the part inside its feature (0-based, in file order). */
	index:Int,
	/** True for a polygon's outer ring and for line geometries, false for holes. */
	outer:Bool,
	/**
	 * Group name of this part, unique within the chart: the feature name for the
	 * first outer ring, `"<name> (part N)"` for further polygons of a
	 * `MultiPolygon` and `"<name> (hole N)"` for holes. The geo calculation uses
	 * it to keep the parts apart, so the renderer draws them as separate
	 * subpaths of one path instead of connecting them.
	 */
	group:String,
	/** Part data: `x` = longitude, `y` = latitude, both in **degrees**. */
	data:TrailData<Float, Float>
}

/** One GeoJSON feature with its geometry parts. */
typedef GeoJsonFeature = {
	/** `properties.name` when present, otherwise `feature_<index>`. */
	name:String,
	/** GeoJSON geometry type, e.g. `"Polygon"`, `"MultiPolygon"`, `"LineString"`. */
	geometry:String,
	/** One entry per ring/line, in file order. Empty when the geometry is null. */
	parts:Array<GeoJsonPart>
}

/**
 * Reads GeoJSON (RFC 7946) into the shape the `geo` trail consumes:
 * `x` = longitude (degrees), `y` = latitude (degrees).
 *
 * The trail calculation converts degrees to radians itself, so coordinates are
 * passed through exactly as the file holds them - never pre-convert them.
 *
 * Two entry points:
 *  - `parse` keeps the structure of the file (features, their parts, names and
 *    geometry types) and is what a caller wanting to inspect or filter the data
 *    uses;
 *  - `toTraces` returns ready-made `TraceSpec`s: one trace per feature, with the
 *    feature's rings/lines as its groups, so a `Polygon` with holes becomes one
 *    filled shape whose holes stay holes (the SVG backend fills a single path
 *    with the non-zero winding rule, which is what RFC 7946 ring winding -
 *    outer counter-clockwise, holes clockwise - is for).
 *
 * Not supported: `Point`/`MultiPoint` (the geo trail draws lines and areas, not
 * scattered points) - parsing throws for those instead of drawing something
 * meaningless. `GeometryCollection` is walked recursively.
 *
 * Coordinates are used as-is: a polygon ring's repeated closing coordinate is
 * kept (the renderer closes filled paths, and the duplicate costs one command).
 */
class GeoJson {
	/**
	 * Parses a GeoJSON document into features and parts.
	 *
	 * @param text A GeoJSON string: `FeatureCollection`, `Feature`, a bare
	 *   geometry or a `GeometryCollection`.
	 * @throws Exception On malformed JSON, a missing/unknown geometry type, an
	 *   unsupported point geometry or a non-finite coordinate - a bad
	 *   coordinate would otherwise reach the projection as NaN.
	 */
	public static function parse(text:String):Array<GeoJsonFeature> {
		if (text == null) {
			throw new Exception("GeoJson.parse: no GeoJSON text given.");
		}
		return fromValue(Json.parse(text));
	}

	/** Like `parse`, for an already-decoded JSON value (`haxe.Json.parse` output). */
	public static function fromValue(value:Dynamic):Array<GeoJsonFeature> {
		if (value == null) {
			throw new Exception("GeoJson.fromValue: no GeoJSON value given.");
		}
		switch (geometryType(value)) {
			case "FeatureCollection":
				return featureCollection(value);
			case "Feature":
				final single = featureOf(value, 0);
				return single == null ? [] : [single];
			case _:
				// A bare geometry, or a GeometryCollection: one unnamed feature
				// whose parts are the geometry's rings/lines.
				return [feature("feature_0", value)];
		}
	}

	/**
	 * Parses GeoJSON straight into traces for `ChartSpec.traces`: one trace per
	 * feature, its rings/lines registered as groups.
	 *
	 * @param text A GeoJSON string (see `parse`).
	 * @param style Optional. Trail style applied to every trace (copied per
	 *   trace, so the caller can still tweak one of them afterwards). When
	 *   absent, the spec layer fills its defaults.
	 */
	public static function toTraces(text:String, ?style:TrailStyle):Array<TraceSpec<Float, Float>> {
		final features = parse(text);
		final traces:Array<TraceSpec<Float, Float>> = [];
		final usedIds:Map<String, Bool> = new Map();
		for (i => f in features) {
			if (f.parts.length == 0) {
				continue;
			}
			final x:Array<Float> = [];
			final y:Array<Float> = [];
			final groups:Array<String> = [];
			for (part in f.parts) {
				for (value in part.data.x) {
					x.push(value);
					groups.push(part.group);
				}
				for (value in part.data.y) {
					y.push(value);
				}
			}
			// Trace ids must be unique: a repeated feature name falls back to a
			// suffixed id instead of letting the spec layer throw.
			var id = f.name;
			if (usedIds.exists(id)) {
				id = f.name + "_" + i;
			}
			usedIds.set(id, true);
			traces.push({
				type: geo,
				id: id,
				data: {x: x, y: y, groups: groups},
				style: copyStyle(style)
			});
		}
		return traces;
	}

	static function featureCollection(value:Dynamic):Array<GeoJsonFeature> {
		final raw:Array<Dynamic> = value.features;
		if (raw == null) {
			throw new Exception('GeoJson: "FeatureCollection" without a features array.');
		}
		final features:Array<GeoJsonFeature> = [];
		for (i in 0...raw.length) {
			final parsed = featureOf(raw[i], i);
			if (parsed != null) {
				features.push(parsed);
			}
		}
		return features;
	}

	/** One feature of a collection, or null when it carries no geometry. */
	static function featureOf(raw:Dynamic, index:Int):Null<GeoJsonFeature> {
		if (geometryType(raw) != "Feature") {
			throw new Exception('GeoJson: expected a "Feature" at index $index, found "${geometryType(raw)}".');
		}
		final geometry:Dynamic = raw.geometry;
		if (geometry == null) {
			// A feature without geometry is legal (RFC 7946) and draws nothing.
			return null;
		}
		return feature(featureName(raw.properties, index), geometry);
	}

	/** Builds one feature from a geometry (a collection's geometries included). */
	static function feature(name:String, geometry:Dynamic):GeoJsonFeature {
		return {
			name: name,
			geometry: geometryType(geometry),
			parts: partsOf(name, geometry)
		};
	}

	static function featureName(properties:Dynamic, index:Int):String {
		if (properties != null && Reflect.hasField(properties, "name")) {
			final name = Std.string(Reflect.field(properties, "name"));
			if (name != "" && name != "null") {
				return name;
			}
		}
		return "feature_" + index;
	}

	/** Flattens one geometry into named, numbered parts. */
	static function partsOf(featureName:String, geometry:Dynamic):Array<GeoJsonPart> {
		final collected:Array<{coordinates:Array<Dynamic>, outer:Bool}> = [];
		collectParts(geometry, collected);

		final parts:Array<GeoJsonPart> = [];
		var partCount = 0; // outer rings / lines seen so far
		var holeCount = 0;
		for (i in 0...collected.length) {
			final entry = collected[i];
			var group:String;
			if (entry.outer) {
				group = partCount == 0 ? featureName : featureName + " (part " + partCount + ")";
				partCount++;
			} else {
				holeCount++;
				group = featureName + " (hole " + holeCount + ")";
			}
			parts.push({index: i, outer: entry.outer, group: group, data: ringData(group, entry.coordinates)});
		}
		return parts;
	}

	/** Walks a geometry (nested collections included) and records every ring/line. */
	static function collectParts(geometry:Dynamic, out:Array<{coordinates:Array<Dynamic>, outer:Bool}>):Void {
		if (geometry == null) {
			throw new Exception("GeoJson: geometry is null.");
		}
		final type = geometryType(geometry);
		switch (type) {
			case "Polygon":
				ringsOf(geometry.coordinates, out);
			case "MultiPolygon":
				final polygons:Array<Dynamic> = geometry.coordinates;
				requireArray(polygons, type);
				for (polygon in polygons) {
					ringsOf(polygon, out);
				}
			case "LineString":
				out.push({coordinates: arrayOf(geometry.coordinates, type), outer: true});
			case "MultiLineString":
				final lines:Array<Dynamic> = geometry.coordinates;
				requireArray(lines, type);
				for (line in lines) {
					out.push({coordinates: arrayOf(line, type), outer: true});
				}
			case "GeometryCollection":
				final nested:Array<Dynamic> = geometry.geometries;
				requireArray(nested, type);
				for (child in nested) {
					collectParts(child, out);
				}
			case "Point" | "MultiPoint":
				throw new Exception('GeoJson: geometry type "$type" is not supported by the geo trail (lines and areas only).');
			case _:
				throw new Exception('GeoJson: unknown geometry type "$type".');
		}
	}

	/**
	 * Registers a polygon's rings: the first is the outer ring, the rest are
	 * holes. An empty ring is skipped (it would draw nothing).
	 */
	static function ringsOf(rings:Array<Dynamic>, out:Array<{coordinates:Array<Dynamic>, outer:Bool}>):Void {
		requireArray(rings, "Polygon");
		for (i in 0...rings.length) {
			final coordinates = arrayOf(rings[i], "Polygon ring");
			if (coordinates.length == 0) {
				continue;
			}
			out.push({coordinates: coordinates, outer: i == 0});
		}
	}

	/** Reads one ring/line into trail data: `x` = longitude, `y` = latitude. */
	static function ringData(group:String, coordinates:Array<Dynamic>):TrailData<Float, Float> {
		final x:Array<Float> = [];
		final y:Array<Float> = [];
		for (i in 0...coordinates.length) {
			final position:Dynamic = coordinates[i];
			if (position == null || position.length == null || position.length < 2) {
				throw new Exception('GeoJson: position $i of "$group" is not a [longitude, latitude] pair.');
			}
			final longitude:Float = position[0];
			final latitude:Float = position[1];
			if (!Math.isFinite(longitude) || !Math.isFinite(latitude)) {
				throw new Exception('GeoJson: position $i of "$group" has a non-finite coordinate.');
			}
			x.push(longitude);
			y.push(latitude);
		}
		return {x: x, y: y};
	}

	static function arrayOf(value:Array<Dynamic>, what:String):Array<Dynamic> {
		requireArray(value, what);
		return value;
	}

	static function requireArray(value:Array<Dynamic>, what:String):Void {
		if (value == null) {
			throw new Exception('GeoJson: "$what" without a coordinates array.');
		}
	}

	static function copyStyle(style:TrailStyle):TrailStyle {
		return style == null ? null : Reflect.copy(style);
	}

	static function geometryType(value:Dynamic):String {
		if (value == null || !Reflect.hasField(value, "type")) {
			return null;
		}
		return Std.string(Reflect.field(value, "type"));
	}
}
