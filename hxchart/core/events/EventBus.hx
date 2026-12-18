package hxchart.core.events;

/**
 * Typed, central event dispatcher for one chart. Replaces the untyped handler
 * arrays of `EventLayer.EventHandler`: backends translate raw input into
 * `ChartEvent`s and dispatch them here; consumers subscribe once and receive
 * picks with the chart's actual value types.
 */
class EventBus<Tx, Ty> {
	var handlers:Array<ChartEvent<Tx, Ty>->Void> = [];

	public function new() {}

	/** Subscribes a handler; it receives every dispatched event in order of registration. */
	public function subscribe(handler:ChartEvent<Tx, Ty>->Void):Void {
		handlers.push(handler);
	}

	/** Removes a previously subscribed handler. */
	public function unsubscribe(handler:ChartEvent<Tx, Ty>->Void):Void {
		handlers.remove(handler);
	}

	/** Dispatches an event to all subscribers, in subscription order. */
	public function dispatch(event:ChartEvent<Tx, Ty>):Void {
		for (handler in handlers) {
			handler(event);
		}
	}

	/** Removes all subscribers. */
	public function clear():Void {
		handlers = [];
	}
}