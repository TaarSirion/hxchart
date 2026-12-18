package hxchart.core.events;

import hxchart.core.interaction.PickResult;

/**
 * Typed chart events, dispatched by the chart's `EventBus`. Interaction
 * backends translate input into these events; consumers subscribe once and
 * switch on the variant. `Tx`/`Ty` are the chart's data type parameters, so
 * picks carry the trail's actual value types.
 *
 * - `Hover` / `Leave`: pointer moved onto / away from a pickable element.
 * - `Click`: pointer clicked on a pickable element.
 * - `Select`: a selection (e.g. a brush) covering the listed elements.
 *   Current backends do not dispatch this event.
 * - `Zoom`: an axis domain change, dispatched after a wheel zoom, pan or reset.
 * - `LegendToggle`: a legend entry was toggled.
 */
enum ChartEvent<Tx, Ty> {
	Hover(pick:PickResult<Tx, Ty>);
	Leave;
	Click(pick:PickResult<Tx, Ty>);
	Select(picks:Array<PickResult<Tx, Ty>>);
	Zoom(axisId:String, min:Float, max:Float);
	LegendToggle(group:String);
}