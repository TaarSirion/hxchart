package hxchart.core.geo;

import hxchart.core.utils.Point;

class EqualEarth {
    static final M = 0.866025;
    static final A1 = 1.340264;
    static final A2 = -0.081106;
    static final A3 = 0.000893;
    static final A4 = 0.003796;

    public static function calcProjection(longitude: Float, latitude:Float):Point {
        var intermediteAngle = Math.asin(M * Math.sin(latitude));

        var l2 = Math.pow(intermediteAngle, 2);
        var l6 = Math.pow(intermediteAngle, 6);
        var x = (longitude * Math.cos(intermediteAngle)) / (M * (A1 + 3*A2 *l2 + l6 * (7*A3 + 9*A4*l2)));
        var y = intermediteAngle * (A1 + A2*l2 + l6 *(A3 + A4*l2));
        return new Point(x, y);
    }
}