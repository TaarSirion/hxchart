package hxchart.core.spec;

import haxe.Exception;
import hxchart.core.axis.AxisInfo;
import hxchart.core.axis.AxisTypes;
import hxchart.core.styling.PositionOptions.PositionOption;
import hxchart.core.styling.StyleValue;
import hxchart.core.styling.ValueFormat;
import hxchart.core.tickinfo.FixedTickInfo;
import hxchart.core.tickinfo.NumericTickInfo;
import hxchart.core.trails.Pie;
import hxchart.core.trails.TrailInfo;
import hxchart.core.trails.VoteBar;
import hxchart.core.trails.VoteBar.VoteBarAggregate;
import hxchart.core.utils.CompassOrientation;
import hxchart.core.utils.TextFormatting;
import hxchart.core.utils.Utils;
import hxchart.core.optimization.OptimizationInfo;

/**
 * Turns a `ChartSpec` into the internal compile target: one `TrailInfo` per
 * trail, with axis inference, per-type style defaults, the group registry and
 * the chart palette all filled in one place. Pure core — no haxeui.
 */
class SpecTools {
	/**
	 * Normalize a spec into trail infos with all defaults filled.
	 *
	 * @param defaultColors Optional. Provider for `n` default palette colors
	 *   (e.g. the haxeui layer passes `ColorPalettes.defaultColors`). When
	 *   absent, trails without an explicit `colorPalette` keep a null palette.
	 */
	public static function normalize<Tx, Ty>(spec:ChartSpec<Tx, Ty>, ?defaultColors:Int->Array<Int>):NormalizedChart<Tx, Ty> {
		if (spec.trails == null || spec.trails.length == 0) {
			throw new Exception("A ChartSpec needs at least one trail.");
		}

		final axes = buildAxes(spec);
		final trails:Array<TrailInfo<Tx, Ty>> = [];
		final groups:Map<String, Int> = new Map();
		final orderedGroups:Array<String> = [];
		var groupNumber = 0;
		final usedIds:Map<String, Bool> = new Map();

		for (i => trail in spec.trails) {
			final id = trail.id != null ? trail.id : 'trail_${i}';
			if (usedIds.exists(id)) {
				throw new Exception('Duplicate trail id "$id". Trail ids must be unique.');
			}
			usedIds.set(id, true);

			final trailInfo:TrailInfo<Tx, Ty> = {
				data: trail.data,
				type: trail.type,
				axisInfo: resolveAxisPair(trail, axes.order, axes.infos),
				style: trail.style == null ? {} : trail.style,
				optimizationInfo: trail.optimizationInfo,
				events: trail.events,
				id: id
			};
			trailInfo.validate();
			applyStyleDefaults(trailInfo);

			// A pie has no axes to anchor its categories: every slice is a
			// category of its own, so grouping follows the effective groups. A
			// vote bar's groups are its aggregated category labels.
			final groupNames = switch (trail.type) {
				case pie:
					Pie.effectiveGroups(trailInfo.data);
				case voteBar:
					prepareVoteBar(trailInfo);
				case scatter | line | bar | geo:
					trailInfo.data.getGroups();
			};
			fillAxisData(trailInfo);
			for (group in groupNames) {
				if (!groups.exists(group)) {
					groups.set(group, groupNumber);
					groupNumber++;
					orderedGroups.push(group);
				}
			}
			trails.push(trailInfo);
		}

		validateVoteBarPairs(trails);

		// Chart-wide palette: user palettes first, then defaults from the
		// provider, aligned with the group registry.
		var palette:Array<Int> = [];
		for (trailInfo in trails) {
			if (trailInfo.style.colorPalette != null) {
				palette = palette.concat(trailInfo.style.colorPalette);
			}
		}
		if (palette.length < groupNumber && defaultColors != null) {
			palette = palette.concat(defaultColors(groupNumber - palette.length));
		}
		for (trailInfo in trails) {
			trailInfo.style.groups = groups;
			if (trailInfo.style.colorPalette == null) {
				trailInfo.style.colorPalette = palette;
			}
		}

		final interactions:Array<InteractionSpec> = spec.interactions != null ? spec.interactions : [Tooltip];
		validateInteractions(interactions, axes.order);

		return {
			trails: trails,
			groups: groups,
			groupNames: orderedGroups,
			palette: palette,
			layout: spec.layout,
			interactions: interactions
		};
	}

	/**
	 * Builds the declared axes (or the inferred `"x"`/`"y"` pair) and returns
	 * them as instances plus their declaration order.
	 */
	static function buildAxes<Tx, Ty>(spec:ChartSpec<Tx, Ty>):{order:Array<String>, infos:Map<String, AxisInfo>} {
		final infos:Map<String, AxisInfo> = new Map();
		final order:Array<String> = [];
		final axisSpecs:Array<AxisSpec> = spec.axes != null ? spec.axes : [{id: "x"}, {id: "y"}];
		for (i => axisSpec in axisSpecs) {
			if (infos.exists(axisSpec.id)) {
				throw new Exception('Duplicate axis id "${axisSpec.id}" in ChartSpec.');
			}
			final rotation = switch (axisSpec.rotation) {
				case null:
					if (i == 0) {
						0;
					} else if (i == 1) {
						90;
					} else {
						throw new Exception('Axis "${axisSpec.id}" needs an explicit rotation.');
					}
				case value:
					value;
			}
			infos.set(axisSpec.id, {
				id: axisSpec.id,
				type: axisSpec.type,
				rotation: rotation,
				title: axisSpec.title,
				subTitle: axisSpec.subTitle,
				gridlines: axisSpec.gridlines
			});
			order.push(axisSpec.id);
		}
		return {order: order, infos: infos};
	}

	/** Resolves the `[xAxis, yAxis]` pair of a trail to shared instances. */
	static function resolveAxisPair<Tx, Ty>(trail:TrailSpec<Tx, Ty>, order:Array<String>, infos:Map<String, AxisInfo>):Array<AxisInfo> {
		final ids = trail.axisIds != null ? trail.axisIds : [order[0], order[1]];
		if (ids.length != 2) {
			throw new Exception('Trail "${trail.id}" must reference exactly 2 axes via `axisIds`.');
		}
		return [lookupAxis(ids[0], infos, order), lookupAxis(ids[1], infos, order)];
	}

	static function lookupAxis(id:String, infos:Map<String, AxisInfo>, order:Array<String>):AxisInfo {
		if (!infos.exists(id)) {
			throw new Exception('Unknown axis id "$id". Declared axes: ${order.join(", ")}.');
		}
		return infos.get(id);
	}

	/**
	 * Runs the axis type/tick inference once per axis instance, so shared axes
	 * are inferred from the first trail that uses them. Falls back to the other
	 * axis values when a pie trail leaves one value array null.
	 */
	static function fillAxisData<Tx, Ty>(trailInfo:TrailInfo<Tx, Ty>):Void {
		final xSource:Array<Tx> = trailInfo.data.x != null ? trailInfo.data.x : cast trailInfo.data.y;
		final ySource:Array<Ty> = trailInfo.data.y != null ? trailInfo.data.y : cast trailInfo.data.x;
		trailInfo.axisInfo[0].setAxisInfo(xSource);
		trailInfo.axisInfo[1].setAxisInfo(ySource);
	}

	static function applyStyleDefaults<Tx, Ty>(trailInfo:TrailInfo<Tx, Ty>):Void {
		final style = trailInfo.style;
		if (style.alpha == null) {
			style.alpha = Global(1);
		}
		if (style.size == null) {
			style.size = Global(2);
		}
		if (style.positionOption == null) {
			style.positionOption = PositionOption.stacked;
		}
		if (style.fillAlpha == null) {
			style.fillAlpha = 0.5;
		}
		if (style.borderStyle == null) {
			style.borderStyle = {
				thickness: Global(1),
				alpha: Global(1)
			}
		}
	}

	static function prepareVoteBar<Tx, Ty>(trailInfo:TrailInfo<Tx, Ty>):Array<String> {
		final aggregate = VoteBar.aggregate(trailInfo.data);
		final span = VoteBar.spanValue(aggregate, VoteBar.spanMode(trailInfo.style));
		final style = trailInfo.style;
		final labels = [for (category in aggregate.categories) category.label];
		final barAxis = trailInfo.axisInfo[0];

		barAxis.values = [0, span];
		barAxis.tickInfo = barAxisTickInfo(span);
		barAxis.tickFormat = formatOrCount(style.valueFormat);
		barAxis.tickFormatTotal = span;
		barAxis.gridlines = false;
		trailInfo.axisInfo[1].values = labels;
		trailInfo.axisInfo[1].gridlines = false;
		if (VoteBar.showsValueAxis(style)) {
			trailInfo.valueAxisInfo = buildVoteBarValueAxis(trailInfo, aggregate, span);
		}
		return labels;
	}

	static function barAxisTickInfo(span:Float):NumericTickInfo {
		final tickInfo = new NumericTickInfo(["min" => [0.0], "max" => [span]]);
		final labels = tickInfo.labels.filter(label -> Std.parseFloat(label) <= span);
		if (Std.parseFloat(labels[labels.length - 1]) != span) {
			labels.push(Utils.floatToStringPrecision(span, tickInfo.precision));
		}
		tickInfo.labels = labels;
		tickInfo.tickNum = labels.length;
		tickInfo.min = 0;
		tickInfo.max = span;
		tickInfo.zeroIndex = 0;
		return tickInfo;
	}

	static function buildVoteBarValueAxis<Tx, Ty>(trailInfo:TrailInfo<Tx, Ty>, aggregate:VoteBarAggregate<Tx, Ty>, span:Float):AxisInfo {
		final valueAxis = trailInfo.style.valueAxis;
		final format = formatOrCount(valueAxis != null ? valueAxis.format : null);
		final labels = [""];
		for (category in aggregate.categories) {
			labels.push(switch (format) {
				case percent: TextFormatting.formatPercentLabel(category.sum, span);
				case count: Std.string(category.sum);
			});
		}
		return {
			id: '${trailInfo.id}_value',
			rotation: 90,
			labelSide: CompassOrientation.E,
			type: AxisTypes.categorical,
			tickMargin: trailInfo.axisInfo[1].tickMargin,
			tickInfo: new FixedTickInfo(labels),
			gridlines: false,
			tickFormat: format,
			tickFormatTotal: span,
			showLine: valueAxis != null && valueAxis.showLine == true,
			showTicks: valueAxis != null && valueAxis.showTicks == true
		};
	}

	static function formatOrCount(format:Null<ValueFormat>):ValueFormat {
		return format != null ? format : ValueFormat.count;
	}

	static function validateVoteBarPairs<Tx, Ty>(trails:Array<TrailInfo<Tx, Ty>>):Void {
		final trailCountByPair:Map<String, Int> = new Map();
		for (trailInfo in trails) {
			final pair = pairKeyOf(trailInfo);
			trailCountByPair.set(pair, (trailCountByPair.get(pair) ?? 0) + 1);
		}
		for (trailInfo in trails) {
			if (trailInfo.type == voteBar && trailCountByPair.get(pairKeyOf(trailInfo)) > 1) {
				throw new Exception('A vote bar must be the only trail on its axes. Trail "${trailInfo.id}" shares its axes with another trail.');
			}
		}
	}

	static function pairKeyOf<Tx, Ty>(trailInfo:TrailInfo<Tx, Ty>):String {
		return '${trailInfo.axisInfo[0].id}|${trailInfo.axisInfo[1].id}';
	}

	static function validateInteractions(interactions:Array<InteractionSpec>, axisOrder:Array<String>):Void {
		for (interaction in interactions) {
			switch (interaction) {
				case Zoom(axisIds):
					if (axisIds == null) {
						continue; // zoom all axes
					}
					for (id in axisIds) {
						if (!axisOrder.contains(id)) {
							throw new Exception('Zoom references unknown axis id "$id". Declared axes: ${axisOrder.join(", ")}.');
						}
					}
				case _:
			}
		}
	}
}
