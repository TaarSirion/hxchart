package hxchart.core.trails;

import hxchart.core.utils.Point;
import hxchart.core.data.DataLayer;
import hxchart.core.data.ValueAccess.ValueAccess;
import hxchart.core.data.ValueAccess.ValueAccessFactory;
import hxchart.core.styling.TrailStyle;
import hxchart.core.coordinates.CoordinateSystem;
import hxchart.core.geo.EqualEarth;

/**
 * Longitude/latitude data of a geo trail, projected into a planar coordinate.
 *
 * `longitude`/`latitude` are kept in radians (the form the projection math
 * consumes), `coords` is the projected point.
 */
typedef GeoData<Tx, Ty> = {
	longitude:Float,
	latitude:Float,
	coords:Point
}

/**
 * Geo trail: projects the trail's longitude/latitude data through the
 * `EqualEarth` projection and keeps the projected point per data index.
 *
 * The data is grouped like the other trail calculations: one bucket per
 * registered group, in registry order. A group is one ring / one line of the
 * geometry, so a renderer draws each group as its own subpath and never
 * connects the end of one state (or the outer ring of a polygon) to the start
 * of the next - which is what makes a `Polygon` with holes and a `MultiPolygon`
 * drawable from a single trail (`GeoJson.toTrailData` produces exactly that).
 *
 * The projection itself is still the current draft: the calculation is left
 * untouched here.
 *
 * `coordSystem` is accepted for parity with the other trail calculations and
 * is not read: the projected points live in the projection's own coordinate
 * space, which the backend fits into its canvas.
 */
class Geo<Tx, Ty> implements DataLayer<Tx, Ty> {
	public var coordSystem:CoordinateSystem;

	public var colors:Array<Int>;

	public var trailInfo:TrailInfo<Tx, Ty>;

	/**
	 * Projected data points per group, aligned with the group registry
	 * (`TrailStyle.groups`), in data order inside each group.
	 */
	public var dataByGroup:Array<Array<GeoData<Tx, Ty>>> = [];

	var xAccess:ValueAccess<Tx>;
	var yAccess:ValueAccess<Ty>;

	public function new(trailInfo:TrailInfo<Tx, Ty>, coordSystem:CoordinateSystem) {
		xAccess = ValueAccessFactory.fromAxisType(trailInfo.axisInfo[0].type);
		yAccess = ValueAccessFactory.fromAxisType(trailInfo.axisInfo[1].type);

		this.coordSystem = coordSystem;

		this.trailInfo = trailInfo;
	}

	public function validateChart() {
		setData(trailInfo.data, trailInfo.style);
		positionData(trailInfo.style);
	}

	/**
	 * Builds one record per data index: `x` is the longitude, `y` the latitude,
	 * both converted to radians with the draft's conversion (unchanged), and
	 * files the record into the bucket of its group.
	 */
	public function setData(newData:TrailData<Tx, Ty>, style:TrailStyle):Void {
		dataByGroup = [];
		final registry = style != null ? style.groups : null;
		final buckets = registry != null ? countGroups(registry) : 1;
		for (i in 0...buckets) {
			dataByGroup.push([]);
		}
		final groupsArr = newData.getGroups();
		for (i in 0...newData.x.length) {
			// A trail built without a group registry (a direct calculation call)
			// lands in the single bucket; an unregistered name falls back to it
			// too instead of failing the whole calculation.
			var groupIndex = 0;
			if (registry != null) {
				final index = registry.get(groupsArr[i]);
				groupIndex = index == null ? 0 : index;
			}
			if (groupIndex >= dataByGroup.length) {
				continue;
			}
			dataByGroup[groupIndex].push({
				longitude: xAccess.toNumber(newData.x[i]) * Math.PI / 180,
				latitude: yAccess.toNumber(newData.y[i]) * Math.PI / 180,
				coords: new Point(0, 0)
			});
		}
	}

	static function countGroups(registry:Map<String, Int>):Int {
		var count = 0;
		for (_ in registry.keys()) {
			count++;
		}
		return count;
	}

	/** Projects every record (the projection call of the draft, unchanged). */
	public function positionData(style:TrailStyle):Void {
		for (group in dataByGroup) {
			for (v in group) {
				v.coords = EqualEarth.calcProjection(v.longitude, v.latitude);
			}
		}
	}
}
