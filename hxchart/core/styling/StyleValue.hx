package hxchart.core.styling;

/**
 * A typed container for a styling value that may be applied globally to all
 * points, per point (index into the data arrays), or per group.
 * @param value A single value applied to every data point.
 * @param values One value per data point (same index as the data arrays).
 * @param groupValues One value per group, keyed by the order of `style.groups`.
 */
enum StyleValue<T> {
	Global(value:T);
	PerPoint(values:Array<T>);
	PerGroup(groupValues:Array<T>);
}
