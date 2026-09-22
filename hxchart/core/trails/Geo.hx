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
 * Work in progress: the data is held as one flat, index-aligned list (the
 * `dataByGroup` name is kept from the original draft, but no grouping is
 * applied yet) and the projection itself is still the current draft - the
 * calculation is deliberately left untouched here, this class only provides
 * the wiring needed for a renderer to draw it.
 *
 * `coordSystem` is accepted for parity with the other trail calculations and
 * is not read: the projected points live in the projection's own coordinate
 * space, which the backend fits into its canvas.
 */
class Geo<Tx, Ty> implements DataLayer<Tx, Ty> {
	public var coordSystem:CoordinateSystem;

	public var colors:Array<Int>;

	public var trailInfo:TrailInfo<Tx, Ty>;

	/** Projected data points, in data order (see the class doc on grouping). */
	public var dataByGroup:Array<GeoData<Tx, Ty>> = [];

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
	 * both converted to radians with the draft's conversion (unchanged).
	 */
	public function setData(newData:TrailData<Tx, Ty>, style:TrailStyle):Void {
		dataByGroup = [];
		for (i in 0...newData.x.length) {
			dataByGroup.push({
				longitude: xAccess.toNumber(newData.x[i]) * Math.PI / 180,
				latitude: yAccess.toNumber(newData.y[i]) * Math.PI / 180,
				coords: new Point(0, 0)
			});
		}
	}

	/** Projects every record (the projection call of the draft, unchanged). */
	public function positionData(style:TrailStyle):Void {
		for (v in dataByGroup) {
			v.coords = EqualEarth.calcProjection(v.longitude, v.latitude);
		}
	}
}
