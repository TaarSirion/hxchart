// Haxe unit tests for the typed event bus.
package hxchart.tests;

import hxchart.core.events.ChartEvent;
import hxchart.core.events.EventBus;
import hxchart.core.interaction.PickResult;
import hxchart.core.interaction.PickResult;
import hxchart.core.utils.Point;
import utest.Assert;

class TestEventBus extends utest.Test {
	static function pick(trailId:String):PickResult<Float, Float> {
		return {
			trailId: trailId,
			pointIndex: 0,
			groupIndex: 0,
			group: "G1",
			values: {x: 0.0, y: 0.0}
		};
	}

	public function testDispatchInSubscriptionOrder() {
		var bus = new EventBus();
		var order:Array<String> = [];
		bus.subscribe(event -> order.push("first:" + Std.string(event != null)));
		bus.subscribe(event -> order.push("second"));
		bus.dispatch(Hover(pick("trail_0")));
		Assert.equals(2, order.length, "Both handlers ran");
		Assert.equals("first:true", order[0], "Subscription order is preserved");
		Assert.equals("second", order[1]);
	}

	public function testLeaveAfterHover() {
		var bus = new EventBus();
		var events:Array<ChartEvent<Float, Float>> = [];
		bus.subscribe(event -> events.push(event));
		bus.dispatch(Hover(pick("trail_0")));
		bus.dispatch(Leave);
		Assert.equals(2, events.length);
		switch (events[0]) {
			case Hover(p):
				Assert.equals("trail_0", p.trailId);
			case _:
				Assert.fail("First event should be Hover");
		}
		switch (events[1]) {
			case Leave:
			case _:
				Assert.fail("Second event should be Leave");
		}
	}

	public function testClickAndOtherVariants() {
		var bus = new EventBus();
		var events:Array<ChartEvent<Float, Float>> = [];
		bus.subscribe(event -> events.push(event));
		bus.dispatch(Click(pick("trail_1")));
		bus.dispatch(Select([pick("trail_0")]));
		bus.dispatch(Zoom("time", 0.0, 10.0));
		bus.dispatch(LegendToggle("G1"));
		Assert.equals(4, events.length);
		switch (events[2]) {
			case Zoom(axisId, min, max):
				Assert.equals("time", axisId);
				Assert.floatEquals(0.0, min);
				Assert.floatEquals(10.0, max);
			case _:
				Assert.fail("Third event should be Zoom");
		}
	}

	public function testUnsubscribe() {
		var bus = new EventBus();
		var count = 0;
		var handler = event -> count++;
		bus.subscribe(handler);
		bus.dispatch(Hover(pick("t")));
		bus.unsubscribe(handler);
		bus.dispatch(Hover(pick("t")));
		Assert.equals(1, count, "Unsubscribed handler no longer receives events");
	}

	public function testClear() {
		var bus = new EventBus();
		var count = 0;
		bus.subscribe(event -> count++);
		bus.clear();
		bus.dispatch(Hover(pick("t")));
		Assert.equals(0, count, "Clear removes all subscribers");
	}
}