package hxchart.core.interaction;

import hxchart.core.utils.Point;

/**
 * Result of a hit test: identifies the picked element and carries the data
 * needed to render a tooltip.
 *
 * Core hit testers fill the identity fields (trail/point/group); the renderer
 * that owns the element enriches the result with the visual fields.
 * @param trailId Id of the trail the element belongs to.
 * @param pointIndex Index of the element within its group's data.
 * @param groupIndex Index of the element's group.
 * @param group Name of the element's group.
 * @param values The picked element's x/y values, with the trail's actual type
 *   parameters (Float/String/Date). Interpolated along the segment for line
 *   picks (`interpolated`), exact data values otherwise.
 * @param interpolated Optional. True when the values are interpolated at the
 *   anchor position on a line segment rather than exact data values.
 * @param color Optional. Fill color of the element.
 * @param alpha Optional. Fill alpha of the element.
 * @param size Optional. Point size of the element (scatter only).
 * @param borderThickness Optional.
 * @param corePoint Optional. Core-space anchor of the hover (element position
 *   or interpolated line anchor).
 */
typedef PickResult<Tx, Ty> = {
	trailId:String,
	pointIndex:Int,
	groupIndex:Int,
	group:String,
	values:{x:Tx, y:Ty},
	?interpolated:Bool,
	?color:Int,
	?alpha:Float,
	?size:Float,
	?borderThickness:Float,
	?corePoint:Point
}