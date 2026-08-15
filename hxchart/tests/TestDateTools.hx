package hxchart.tests;

import haxe.Timer;
import hxchart.core.utils.DateTools;
import utest.Assert;
import utest.Test;

class TestDateTools extends Test {
	function testCalcDaysBetween() {
		final min = new Date(2025, 1, 1, 0, 0, 0);
		final max = new Date(2024, 1, 3, 0, 0, 0);
		Assert.raises(function() DateTools.calcDaysBetween(min, max));

		final min = new Date(2025, 1, 1, 0, 0, 0);
		final max = new Date(2025, 0, 3, 0, 0, 0);
		Assert.raises(function() DateTools.calcDaysBetween(min, max));

		final min = new Date(2025, 1, 2, 0, 0, 0);
		final max = new Date(2025, 1, 1, 0, 0, 0);
		Assert.raises(function() DateTools.calcDaysBetween(min, max));

		// Testing if days in the same month and year get calculated correctly
		final min = new Date(2025, 1, 1, 0, 0, 0);
		final max = new Date(2025, 1, 3, 0, 0, 0);
		final daysBetween = DateTools.calcDaysBetween(min, max);
		Assert.equals(3, daysBetween[0]);

		// Testing if days in different months, but same year get calculated correctly
		final min = new Date(2025, 1, 1, 0, 0, 0);
		final max = new Date(2025, 2, 3, 0, 0, 0);
		final daysBetween = DateTools.calcDaysBetween(min, max);
		Assert.equals(28, daysBetween[0]);
		Assert.equals(3, daysBetween[1]);

		// Testing if days in the same month but different years get calculated correctly
		final min = new Date(2024, 1, 1, 0, 0, 0);
		final max = new Date(2025, 1, 3, 0, 0, 0);
		final daysBetween = DateTools.calcDaysBetween(min, max);
		Assert.equals(13, daysBetween.length);
		Assert.equals(28, daysBetween[0]);
		Assert.equals(3, daysBetween[12]);

		// Testing if days in different months and years get calculated correctly
		final min = new Date(2024, 1, 3, 0, 0, 0);
		final max = new Date(2025, 2, 5, 0, 0, 0);
		final daysBetween = DateTools.calcDaysBetween(min, max);
		Assert.equals(14, daysBetween.length);
		Assert.equals(26, daysBetween[0]);
		Assert.equals(5, daysBetween[13]);
	}

	function testFormatDaysPerMonth() {
		final min = new Date(2025, 1, 1, 0, 0, 0);
		final max = new Date(2025, 1, 3, 0, 0, 0);
		final formattedDays = DateTools.formatDaysPerMonth(min, max);
		Assert.equals(3, formattedDays.length);
		Assert.contains("2025-02-01", formattedDays);

		final min = new Date(2025, 1, 1, 0, 0, 0);
		final max = new Date(2025, 2, 3, 0, 0, 0);
		final formattedDays = DateTools.formatDaysPerMonth(min, max);
		Assert.equals(31, formattedDays.length);
		Assert.contains("2025-03-01", formattedDays);
	}
}
