package hxchart.core.utils;

import haxe.Exception;

class DateTools {
	public static function calcDaysBetween(min:Date, max:Date):Array<Int> {
		function isNegative(value:Int)
			value < 0;

		var daysPerMonth = [];

		final distYears = max.getFullYear() - min.getFullYear();
		final distMonths = max.getMonth() - min.getMonth();
		final distDays = max.getDate() - min.getDate();
		final dateObj = {years: distYears, months: distMonths, days: distDays};
		switch dateObj {
			case {years: _ < 0 => true}:
				throw new Exception("max needs to be after min.");
			case {years: 0, months: _ < 0 => true}:
				throw new Exception("max needs to be after min.");
			case {years: 0, months: 0, days: _ < 0 => true}:
				throw new Exception("max needs to be after min.");
			case {years: 0, months: 0, days: _ < 0 => false}:
				return [distDays + 1];
			case {years: 0, months: _ < 0 => false}:
				for (m in min.getMonth()...(max.getMonth() + 1)) {
					var d = new Date(min.getFullYear(), m, 1, 0, 0, 0);
					daysPerMonth.push(std.DateTools.getMonthDays(d));
				}
				daysPerMonth[0] = daysPerMonth[0] - (min.getDate() - 1);
				daysPerMonth[daysPerMonth.length - 1] = max.getDate();
				return daysPerMonth;
			case {years: _ < 0 => false}:
				for (year in min.getFullYear()...(max.getFullYear() + 1)) {
					var start = 0;
					var end = 12;
					if (year == min.getFullYear()) {
						start = min.getMonth();
					}
					if (year == max.getFullYear()) {
						end = max.getMonth() + 1;
					}
					for (m in start...end) {
						var d = new Date(year, m, 1, 0, 0, 0);
						daysPerMonth.push(std.DateTools.getMonthDays(d));
					}
				}
				daysPerMonth[0] = daysPerMonth[0] - min.getDate();
				daysPerMonth[daysPerMonth.length - 1] = max.getDate();
				return daysPerMonth;
		}
	}

	/**
	 * Adds a number of days to a date and returns a new Date.
	 * Uses UTC milliseconds, so it is exact for whole-day steps that do not
	 * cross a daylight-saving-time boundary in a local-timezone context.
	 * @param date The starting date.
	 * @param days Number of days to add. Can be negative to go backwards.
	 * @return A new Date shifted by `days` days.
	 */
	public static function addDays(date:Date, days:Int):Date {
		return Date.fromTime(date.getTime() + days * 86400000);
	}

	public static function formatDaysPerMonth(min:Date, max:Date, format:String = "%Y-%m-%d"):Array<String> {
		var formattedDays = [];
		var daysPerMonth = calcDaysBetween(min, max);

		final startDay = min.getDate();
		final startMonth = min.getMonth();
		final startYear = min.getFullYear();

		var startDayInMonth = startDay;
		var currentMonth = startMonth;
		var currentYear = startYear;
		for (days in daysPerMonth) {
			for (i in startDayInMonth...(days + 1)) {
				var date = new Date(currentYear, currentMonth, i, 0, 0, 0);
				formattedDays.push(std.DateTools.format(date, format));
			}
			startDayInMonth = 1;
			currentMonth++;
			if (currentMonth % 12 == 0) {
				currentMonth = 0;
				currentYear++;
			}
		}
		return formattedDays;
	}
}
