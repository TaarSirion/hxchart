package hxchart.core.styling;

/**
 * What the value axis of a vote bar spans.
 *
 * - `total`: the combined value of every category, so each bar shows its share
 *   of all votes (`2/4/4` spans `0..10`).
 * - `max`: the largest category, so the longest bar fills the plot
 *   (`2/4/4` spans `0..4`).
 */
enum VoteBarSpan {
	total;
	max;
}
