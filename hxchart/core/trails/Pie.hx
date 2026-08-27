package hxchart.core.trails;

import hxchart.core.utils.Trigonometry;
import hxchart.core.utils.Point;
import hxchart.core.styling.TrailStyle;
import haxe.Exception;
import hxchart.core.data.ValueAccess;
import hxchart.core.coordinates.CoordinateSystem;
import hxchart.core.data.DataLayer;

typedef PieSegment = {
	anchor1:Point,
	anchor2:Point,
	control1:Point,
	control2:Point
}

typedef PieData<Tx, Ty> = {
	values:{
		x:Tx, y:Ty
	},
	segments:Array<PieSegment>,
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
		for (i => group in dataByGroup) {
			for (j => dataPoint in group) {
				var endAngle:Float = ((xAccess.kind == Numeric ? xAccess.toNumber(dataPoint.values.x) : yAccess.toNumber(dataPoint.values.y)) / sumAllPoints) * 360; // angle in degrees
				if (i == 0 && j == 0) {
					dataPoint.startAngle = 0;
					dataPoint.endAngle = endAngle;
					continue;
				}
				dataPoint.startAngle = group[j - 1].endAngle;
				dataPoint.endAngle = dataPoint.startAngle + endAngle;

				var degAngle = (dataPoint.endAngle - dataPoint.startAngle);
				var splits = Math.ceil(degAngle / 90);
				var angleAfterStart = dataPoint.startAngle;
				dataPoint.segments[splits - 1] = {
					anchor1: new Point(0, 0),
					anchor2: new Point(0, 0),
					control1: new Point(0, 0),
					control2: new Point(0, 0)
				};
				for (i in 0...splits) {
					var segAngle = degAngle / splits;

					var segStart = Trigonometry.positionEndpoint(center, angleAfterStart, radius);
					var segEnd = Trigonometry.positionEndpoint(center, angleAfterStart + segAngle, radius);

					var angle = (segAngle * Math.PI / 180);

					var k = 4 / 3 * Math.tan(angle / 4);

					var tx1 = -Math.sin(angleAfterStart * Math.PI / 180);
					var ty1 = Math.cos(angleAfterStart * Math.PI / 180);
					var tx2 = Math.sin((angleAfterStart + segAngle) * Math.PI / 180);
					var ty2 = -Math.cos((angleAfterStart + segAngle) * Math.PI / 180);

					// Control points are offset from endpoints by r * k along the tangent
					var cp1x = segStart.x + tx1 * radius * k;
					var cp1y = segStart.y + ty1 * radius * k;
					var cp2x = segEnd.x + tx2 * radius * k;
					var cp2y = segEnd.y + ty2 * radius * k;

					dataPoint.segments[i].anchor1 = segStart;
					dataPoint.segments[i].anchor2 = segEnd;
					dataPoint.segments[i].control1.x = cp1x;
					dataPoint.segments[i].control1.y = cp1y;
					dataPoint.segments[i].control2.x = cp2x;
					dataPoint.segments[i].control2.y = cp2y;

					angleAfterStart += segAngle;
				}
			}
		}
	}
}
