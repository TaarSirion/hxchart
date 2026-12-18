package hxchart.core.utils;

typedef ArcSegment = {
	anchor1:Point,
	anchor2:Point,
	control1:Point,
	control2:Point
}

class Trigonometry {
	/**
	 * Generate and position the new endpoint according to a strting point, rotation around that starting point and length from starting point.
	 * @param startPoint 
	 * @param rotation 
	 * @param length 
	 * 
	 * @return Point
	 */
	public static function positionEndpoint(startPoint:Point, rotation:Float, length:Float) {
		var endPoint = new Point(startPoint.x + length, startPoint.y + 0);
		var rad = rotation * Math.PI / 180;
		var s = Math.sin(rad);
		var c = Math.cos(rad);
		endPoint.x -= startPoint.x;
		endPoint.y -= startPoint.y;
		var x = endPoint.x * c - endPoint.y * s;
		var y = endPoint.x * s + endPoint.y * c;
		return new Point(x + startPoint.x, y + startPoint.y);
	}

	public static function calculateArc(startAngle:Float, endAngle:Float, center:Point, radius:Float):Array<ArcSegment> {
		var segments:Array<ArcSegment> = [];

		final degAngle = (endAngle - startAngle);
		if (degAngle <= 0) {
			return segments;
		}
		final splits = Math.ceil(degAngle / 90);
		var angleAfterStart = startAngle;
		for (i in 0...splits) {
			final segAngle = degAngle / splits;

			final segStart = Trigonometry.positionEndpoint(center, angleAfterStart, radius);
			final segEnd = Trigonometry.positionEndpoint(center, angleAfterStart + segAngle, radius);

			final angle = (segAngle * Math.PI / 180);

			// The special value needed for calculating the control points for an arc segment
			final k = 4 / 3 * Math.tan(angle / 4);

			final tx1 = -Math.sin(angleAfterStart * Math.PI / 180);
			final ty1 = Math.cos(angleAfterStart * Math.PI / 180);
			final tx2 = Math.sin((angleAfterStart + segAngle) * Math.PI / 180);
			final ty2 = -Math.cos((angleAfterStart + segAngle) * Math.PI / 180);

			// Control points are offset from endpoints by r * k along the tangent
			final cp1x = segStart.x + tx1 * radius * k;
			final cp1y = segStart.y + ty1 * radius * k;
			final cp2x = segEnd.x + tx2 * radius * k;
			final cp2y = segEnd.y + ty2 * radius * k;

			segments[i] = {
				anchor1: segStart,
				anchor2: segEnd,
				control1: new Point(cp1x, cp1y),
				control2: new Point(cp2x, cp2y)
			};

			angleAfterStart += segAngle;
		}
		return segments;
	}
}
