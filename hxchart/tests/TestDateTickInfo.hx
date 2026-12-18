package hxchart.tests;

import hxchart.core.tickinfo.DateTickInfo;
import hxchart.core.utils.DateTools;
import utest.Assert;

class TestDateTickInfo extends utest.Test {
	function testCustomTicks() {
		var d1 = new Date(2025, 0, 1, 0, 0, 0);
		var d2 = new Date(2025, 0, 3, 0, 0, 0);
		var d3 = new Date(2025, 0, 2, 0, 0, 0);
		var tickInfo = new DateTickInfo(["ticks" => [d1, d2, d3]]);
		Assert.equals(3, tickInfo.tickNum);
		Assert.equals(0, tickInfo.zeroIndex);
		// Ticks should be unique and sorted
		Assert.equals(d1.getTime(), tickInfo.ticks[0].getTime());
		Assert.equals(d3.getTime(), tickInfo.ticks[1].getTime());
		Assert.equals(d2.getTime(), tickInfo.ticks[2].getTime());
		Assert.equals("2025-01-01", tickInfo.labels[0]);
		Assert.equals("2025-01-03", tickInfo.labels[2]);
	}

	function testMinMaxGeneratesTicks() {
		var min = new Date(2025, 0, 1, 0, 0, 0);
		var max = new Date(2025, 0, 10, 0, 0, 0);
		var tickInfo = new DateTickInfo(["min" => [min], "max" => [max]]);
		// 10 days -> step 1 -> 10 ticks
		Assert.equals(10, tickInfo.tickNum);
		Assert.equals(0, tickInfo.zeroIndex);
		Assert.equals(1, tickInfo.tickDist);
		Assert.equals(10, tickInfo.ticks.length);
		Assert.equals(min.getTime(), tickInfo.ticks[0].getTime());
		Assert.equals(max.getTime(), tickInfo.ticks[tickInfo.ticks.length - 1].getTime());
		Assert.equals("2025-01-01", tickInfo.labels[0]);
		Assert.equals("2025-01-10", tickInfo.labels[tickInfo.labels.length - 1]);
	}

	function testMinMaxLargeRangeUsesLargerStep() {
		var min = new Date(2025, 0, 1, 0, 0, 0);
		var max = new Date(2025, 5, 1, 0, 0, 0); // ~151 days
		var tickInfo = new DateTickInfo(["min" => [min], "max" => [max]]);
		// ~151 days / 16 target ticks ~= 9.4 days -> month unit, count 1.
		Assert.equals(1, tickInfo.tickDist);
		Assert.isTrue(tickInfo.tickNum <= 16, "tickNum should be at most 16, was " + tickInfo.tickNum);
		Assert.equals(tickInfo.ticks.length, tickInfo.tickNum);
		// The last tick must cover max so every data value is bracketed.
		Assert.isTrue(tickInfo.ticks[tickInfo.ticks.length - 1].getTime() >= max.getTime(),
			"Last tick should cover max");
	}

	function testCustomFormat() {
		var min = new Date(2025, 0, 1, 0, 0, 0);
		var max = new Date(2025, 0, 3, 0, 0, 0);
		var tickInfo = new DateTickInfo(["min" => [min], "max" => [max]], "%d.%m.%Y");
		Assert.equals("01.01.2025", tickInfo.labels[0]);
		Assert.equals("03.01.2025", tickInfo.labels[2]);
	}

	function testAddDays() {
		var d = new Date(2025, 0, 1, 0, 0, 0);
		var next = DateTools.addDays(d, 1);
		Assert.equals(2, next.getDate());
		var prev = DateTools.addDays(d, -1);
		Assert.equals(31, prev.getDate());
		Assert.equals(11, prev.getMonth());
	}
}
