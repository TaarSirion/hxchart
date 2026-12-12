package hxchart.core.styling;

/**
 * How a tick label is written.
 *
 * - `count`: the tick's own value, as produced by its tick info.
 * - `percent`: a plain numeric label as a share of `AxisInfo.tickFormatTotal`,
 *   written with one decimal and a trailing `.0` trimmed (`38.5 %`, `40 %`).
 *
 * Labels that are not plain numbers keep their text in either case.
 */
enum ValueFormat {
	count;
	percent;
}
