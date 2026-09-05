package hxchart.core.trails;

import hxchart.core.utils.Trigonometry;
import hxchart.core.utils.Point;
import hxchart.core.styling.TrailStyle;
import haxe.Exception;
import hxchart.core.data.ValueAccess;
import hxchart.core.coordinates.CoordinateSystem;
import hxchart.core.data.DataLayer;

typedef PieData<Tx, Ty> = {
	values:{
		x:Tx, y:Ty
	},
	segments:Array<ArcSegment>,
	startAngle:Float,
	endAngle:Float,
	alpha:Float,
	color:Int,
	borderAlpha:Float,
	borderColor:Int,
	borderThickness:Float,
	allowed:Bool
}

class Pie<Tx, Ty> implements DataLayer<Tx, Ty> {
	public var coordSystem:CoordinateSystem;

	public var colors:Array<Int>;

	public var trailInfo:TrailInfo<Tx, Ty>;

	public var dataByGroup:Array<Array<PieData<Tx, Ty>>> = [];

	var xAccess:ValueAccess<Tx>;
	var yAccess:ValueAccess<Ty>;

	var sumAllPoints:Float = 0;
	var sumPerGroup:Array<Float> = [];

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

	public function setData(newData:TrailData<Tx, Ty>, style:TrailStyle):Void {
		colors = [];
		dataByGroup = [];
		sumPerGroup = [];
		var x = newData.x;
		var y = newData.y;
		var groupsArr = newData.getGroups();
		var uniqueGroupsNum = 0;

		for (key in style.groups.keys()) {
			uniqueGroupsNum++;
			dataByGroup.push([]);
			sumPerGroup.push(0);
		}

		sumAllPoints = 0;
		for (i in 0...x.length) {
			var group = groupsArr[i];
			var groupIndex = style.groups.get(group);

			if (xAccess.kind == Numeric) {
				sumAllPoints += xAccess.toNumber(x[i]);
				sumPerGroup[groupIndex] += xAccess.toNumber(x[i]);
			} else {
				sumAllPoints += yAccess.toNumber(y[i]);
				sumPerGroup[groupIndex] += yAccess.toNumber(y[i]);
			}
			dataByGroup[groupIndex].push({
				values: {
					x: x[i],
					y: y[i]
				},
				segments: [],
				alpha: 1,
				borderAlpha: 1,
				borderColor: 0x000000,
				color: style.colorPalette[groupIndex],
				allowed: true,
				borderThickness: 1,
				endAngle: 0,
				startAngle: 0
			});
		}
	}

	public function positionData(style:TrailStyle):Void {
		final centerX = (coordSystem.end.x - coordSystem.start.x) / 2;
		final centerY = (coordSystem.end.y - coordSystem.start.y) / 2;
		final center = new Point(centerX, centerY);

		final radius = Math.min(centerX, centerY);

		// All slices share one pie, so the angles accumulate across all groups.
		var lastAngle:Float = 0;
		for (group in dataByGroup) {
			for (dataPoint in group) {
				final sweepAngle:Float = ((xAccess.kind == Numeric ? xAccess.toNumber(dataPoint.values.x) : yAccess.toNumber(dataPoint.values.y)) / sumAllPoints) * 360; // angle in degrees
				dataPoint.startAngle = lastAngle;
				dataPoint.endAngle = lastAngle + sweepAngle;
				dataPoint.segments = Trigonometry.calculateArc(dataPoint.startAngle, dataPoint.endAngle, center, radius);
				lastAngle = dataPoint.endAngle;
			}
		}
	}
}
