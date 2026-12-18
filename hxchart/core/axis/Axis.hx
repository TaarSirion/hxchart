package hxchart.core.axis;

import hxchart.core.utils.ArrayTools;
import haxe.Exception;
import hxchart.core.utils.Trigonometry;
import hxchart.core.utils.Point;
import hxchart.core.tick.Tick;
import hxchart.core.utils.CompassOrientation;
import hxchart.core.tickinfo.StringTickInfo;
import hxchart.core.tickinfo.NumericTickInfo;
import hxchart.core.tickinfo.DateTickInfo;
import hxchart.core.tickinfo.FixedTickInfo;
import hxchart.core.styling.ValueFormat;
import hxchart.core.utils.TextFormatting;
import hxchart.core.coordinates.CoordinateSystem;

class Axis {
	public var coordSystem:CoordinateSystem;

	/**
	 * Set and update tick positions on the axis.
	 * @param isUpdate Contains TickInfo and if it should update the positions, or set new ones.
	 */
	public function setTicks(isUpdate:Bool):Void {
		for (i => info in axesInfo) {
			var tickInfo = info.tickInfo;
			var tickNum = tickInfo.tickNum;
			// StringTickInfo and FixedTickInfo have no zero Tick: increase the
			// tick count so that positioning centers the labels. The same
			// increment keeps a fixed label list on a StringTickInfo's rows.
			if (Std.isOfType(tickInfo, StringTickInfo) || Std.isOfType(tickInfo, FixedTickInfo)) {
				tickNum++;
			}

			if (!isUpdate) {
				ticksPerInfo[i] = [];
			}

			var labelPosition:CompassOrientation = S;
			if (info.labelSide != null) {
				labelPosition = info.labelSide;
			} else {
				switch (info.rotation) {
					case 0:
						labelPosition = S;
					case 90:
						labelPosition = W;
					case _:
						labelPosition = S;
				}
			}

			// The tick span runs from the near inset (`tickMargin`) to the far
			// one; on a horizontal axis that far inset is its `endMargin`,
			// which the value axis' labels grow.
			final tickSpan = Math.max(0, info.length - info.tickMargin - info.farTickMargin());
			var tickPos = tickNum > 1 ? tickSpan / (tickNum - 1) : 0;
			// Numeric axes position ticks by VALUE fraction: the domain maps
			// linearly onto the tick span, so zoom/pan anchors stay exactly
			// under the cursor. Evenly spaced labels resolve to the same
			// positions as the index-based layout.
			final numeric = Std.isOfType(tickInfo, NumericTickInfo) ? cast(tickInfo, NumericTickInfo) : null;
			final numericLinear = numeric != null && numeric.max != numeric.min;
			// The percent format applies per label, not per tick-info type: a
			// `FixedTickInfo` carries plain count strings a value axis formats
			// the same way, while non-numeric labels keep their text.
			final percentFormat = info.tickFormat == ValueFormat.percent && info.tickFormatTotal != null
				&& info.tickFormatTotal != 0 && Math.isFinite(info.tickFormatTotal);

			var subTicksPerTick = 0;
			if (tickInfo.useSubTicks) {
				subTicksPerTick = tickInfo.subTicksPerPart;
			}
			var subIndex = 0;
			for (j in 0...tickInfo.tickNum) {
				var tick:Tick = null;
				if (isUpdate) {
					tick = ticksPerInfo[i][j];
				} else {
					tick = new Tick(false, info.rotation);
				}
				var offset = info.tickMargin + j * tickPos;
				if (numericLinear) {
					final fraction = (Std.parseFloat(tickInfo.labels[j]) - numeric.min) / (numeric.max - numeric.min);
					offset = info.tickMargin + fraction * tickSpan;
				}
				var tickPoint = Trigonometry.positionEndpoint(info.start, info.rotation, offset);
				tick.middlePos = tickPoint;
				if (tickInfo.zeroIndex == j && !info.showZeroTick) {
					tick.hidden = true;
				}
				tick.labelPosition = labelPosition;

				tick.text = tickInfo.labels[j];
				if (percentFormat && TextFormatting.isPlainNumber(tick.text)) {
					tick.text = TextFormatting.formatPercentLabel(Std.parseFloat(tick.text), info.tickFormatTotal);
				}
				if (Std.isOfType(tickInfo, DateTickInfo)) {
					var dateInfo = cast(tickInfo, DateTickInfo);
					tick.num = dateInfo.ticks[j].getTime();
				}
				if (!isUpdate) {
					ticksPerInfo[i].push(tick);
				}
			}
			// for (j in 0...subTicksPerTick) {
			// 	if (i == (tickInfo.tickNum - 1)) {
			// 		break;
			// 	}
			// 	var tick = axis.sub_ticks[j];
			// 	var tickPoint = AxisTools.positionEndpoint(tickPoint, axis.axisRotation, (j + 1) * tickPos / (subTicksPerTick + 1));
			// 	tick.left = tickPoint.x;
			// 	tick.top = tickPoint.y;
			// 	tick.text = tickInfo.subLabels[subIndex];
			// 	subIndex++;
			// 	if (!ticksInAxis.isUpdate) {
			// 		axis.sub_ticks.push(tick);
			// 		layer.addComponent(tick);
			// 	}
			// }
		}
	}

	/**
	 * Information on the axes.
	 */
	public var axesInfo(default, set):Array<AxisInfo>;

	private function set_axesInfo(info:Array<AxisInfo>) {
		return axesInfo = info;
	}

	/**
	 * Ticks per drawn axis. 
	 */
	public var ticksPerInfo(default, set):Array<Array<Tick>>;

	private function set_ticksPerInfo(ticks:Array<Array<Tick>>) {
		return ticksPerInfo = ticks;
	}

	/**
	 * Zero Point of all axes.
	 */
	public var zeroPoint(default, set):Point;

	private function set_zeroPoint(point:Point) {
		return zeroPoint = point;
	}

	public var firstGen:Bool = true;

	public function new(axisInfo:Array<AxisInfo>, coordSystem:CoordinateSystem) {
		if (axisInfo == null || axisInfo.length == 0) {
			throw new Exception("No AxisInfo found.");
		}

		if (ArrayTools.any(axisInfo, info -> info.type == null)) {
			throw new Exception("Axis cannot be created without type. You can generate the type via setAxisInfo in AxisInfo or provide one by hand.");
		}

		if (ArrayTools.any(axisInfo, info -> info.tickInfo == null)) {
			throw new Exception("Axis cannot be created without TickInfo. You can generate the TickInfo via setAxisInfo in AxisInfo or provide one by hand.");
		}

		axesInfo = axisInfo;
		ticksPerInfo = [];
		this.coordSystem = coordSystem;

		for (info in axisInfo) {
			ticksPerInfo.push([]);
		}
	}

	final titleSpace:Float = 12;
	final subTitleSpace:Float = 20;

	/**
	 * Positions the startpoints of the axes according to the other axes, titles and margins.
	 */
	/**
	 * Clamped fraction of value 0 along `info`'s axis: numeric axes use the
	 * value fraction (clamped to the plot edges when zero lies outside the
	 * domain), other axes the zeroIndex slot.
	 */
	static function zeroFractionOf(info:AxisInfo, isFirst:Bool):Float {
		if (isFirst && Std.isOfType(info.tickInfo, NumericTickInfo)) {
			final numeric = cast(info.tickInfo, NumericTickInfo);
			if (numeric.max != numeric.min) {
				var fraction = (0 - numeric.min) / (numeric.max - numeric.min);
				fraction = fraction < 0 ? 0 : (fraction > 1 ? 1 : fraction);
				return fraction;
			}
		}
		final slots = info.tickInfo.tickNum - 1;
		return slots > 0 ? info.tickInfo.zeroIndex / slots : 0;
	}

	/**
	 * Core-space offset (along the axis) of the zero tick: for numeric tick
	 * infos the value-fraction of 0 (clamped to the tick span when zero lies
	 * outside the domain), for others the zeroIndex slot.
	 */
	static function zeroPositionOf(info:AxisInfo, length:Float, isFirst:Bool):Float {
		final span = Math.max(0, length - info.tickMargin - info.farTickMargin());
		return info.tickMargin + zeroFractionOf(info, isFirst) * span;
	}

	/**
	 * Re-anchors the origin-crossing axis line into the reserved (smaller)
	 * plot: the zero keeps its relative fraction, so the line stays glued to
	 * value 0 inside the reserved rect instead of snapping to the plot edge.
	 */
	static function reAnchorZero(current:Float, start:Float, oldSpan:Float, newSpan:Float, perpInfo:AxisInfo):Float {
		final newTickSpan = Math.max(0, newSpan - perpInfo.tickMargin - perpInfo.farTickMargin());
		return start + (oldSpan - newSpan) + perpInfo.tickMargin + zeroFractionOf(perpInfo, true) * newTickSpan;
	}

	/**
	 * First plot axis with `rotation`, skipping right-edge value axes. Backends
	 * use it to find the perpendicular plot axis for gridlines and gutters when
	 * a chart also carries a value axis.
	 */
	public function plotAxisOf(rotation:Int):Null<AxisInfo> {
		for (info in axesInfo) {
			if (info.rotation == rotation && !info.isValueAxis()) {
				return info;
			}
		}
		return null;
	}

	public function positionStartPoint() {
		var width = coordSystem.end.x - coordSystem.start.x;
		var height = coordSystem.end.y - coordSystem.start.y;

		this.zeroPoint = new Point(coordSystem.start.x + width / 2, coordSystem.start.y + height / 2);
		// First position zero point according to axes information. Only the first two axes will be considered.
		var xaxesNum:Int = 0;
		var yaxesNum:Int = 0;
		var firstXInfo:AxisInfo = null;
		var firstYInfo:AxisInfo = null;
		for (info in this.axesInfo) {
			var rotation = info.rotation;
			switch (rotation) {
				case 0:
					if (xaxesNum == 0) {
						// The zero point must sit exactly on the zero tick. For
						// numeric axes that is the value-fraction of 0 (clamped
						// to the plot edge when zero is outside the domain).
						this.zeroPoint.x = zeroPositionOf(info, width, xaxesNum == 0);
						firstXInfo = info;
					}
					info.length = width;
					xaxesNum++;
				case 90:
					// A value axis does not cross the origin: it is placed
					// against the plot's right edge, so it must not anchor the
					// zero point nor count as the first vertical plot axis.
					if (!info.isValueAxis()) {
						if (yaxesNum == 0) {
							this.zeroPoint.y = zeroPositionOf(info, height, yaxesNum == 0);
							firstYInfo = info;
						}
						yaxesNum++;
					}
					info.length = height;
				case _:
			}
		}
		// Then we change the height of the axes and position of zeroPoint according to present titles.
		// The reservation decision is sticky per axis info: it is taken once at
		// creation against the default view and reused for every zoom/pan
		// rebuild — re-evaluating the threshold per domain made the plot rect
		// and all tick positions jump whenever the origin-crossing axis line
		// moved across it while dragging. The line itself is re-anchored with
		// its zero fraction preserved, so it stays glued to value 0 inside the
		// reserved rect.
		var newHeight = height;
		var newWidth = width;
		for (info in this.axesInfo) {
			if (info.title == null) {
				continue;
			}
			if (info.title.position != null) {
				continue;
			}
			if (info.titleReservation == null) {
				info.titleReservation = switch (info.rotation) {
					case 0: zeroPoint.y <= coordSystem.start.y + titleSpace;
					case 90: zeroPoint.x <= coordSystem.start.x + titleSpace;
					case _: false;
				};
			}
			if (info.titleReservation != true) {
				continue;
			}
			switch (info.rotation) {
				case 0:
					newHeight = height - titleSpace;
					zeroPoint.y = reAnchorZero(zeroPoint.y, coordSystem.start.y, height, newHeight, firstYInfo);
				case 90:
					newWidth = width - titleSpace;
					zeroPoint.x = reAnchorZero(zeroPoint.x, coordSystem.start.x, width, newWidth, firstXInfo);
				case _:
			}
		}
		// Repeat for subtitles (same sticky decision + fraction-preserving anchor).
		for (info in this.axesInfo) {
			if (info.subTitle == null) {
				continue;
			}
			if (info.title == null) {
				trace("WARNING: Trying to set a subtitle without a title. This is not possible, and the step will be skipped!");
				continue;
			}
			if (info.subTitle.position != null) {
				continue;
			}
			if (info.subTitleReservation == null) {
				info.subTitleReservation = switch (info.rotation) {
					case 0: zeroPoint.y <= coordSystem.start.y + subTitleSpace;
					case 90: zeroPoint.x <= coordSystem.start.x + subTitleSpace;
					case _: false;
				};
			}
			if (info.subTitleReservation != true) {
				continue;
			}
			switch (info.rotation) {
				case 0:
					newHeight = height - subTitleSpace;
					zeroPoint.y = reAnchorZero(zeroPoint.y, coordSystem.start.y, height, newHeight, firstYInfo);
				case 90:
					newWidth = width - subTitleSpace;
					zeroPoint.x = reAnchorZero(zeroPoint.x, coordSystem.start.x, width, newWidth, firstXInfo);
				case _:
			}
		}
		// Lastly set the start positions of the axes according to zeroPoint and newWidth or newHeight.
		// Plot axes run first: a value axis mirrors the vertical plot axis'
		// start, length and tickMargin, so its ticks land on the same rows as
		// the categories.
		for (info in this.axesInfo) {
			if (info.isValueAxis()) {
				continue;
			}
			var rotation = info.rotation;
			if (info.start == null) {
				info.start = new Point(0, 0);
			}
			switch (rotation) {
				case 0:
					var leftEdge = coordSystem.start.x;
					if (width != newWidth) {
						leftEdge = coordSystem.start.x + (width - newWidth);
					}
					info.start.x = leftEdge;

					info.start.y = zeroPoint.y;
					info.length = newWidth;
				case 90:
					var bottomEdge = coordSystem.start.y;
					if (height != newHeight) {
						bottomEdge = coordSystem.start.y + (height - newHeight);
					}
					info.start.y = bottomEdge;

					info.length = newHeight;
					info.start.x = zeroPoint.x;
				case _:
			}
		}

		// Right-edge value axes: the line sits on the plot's right edge, its
		// tick span mirrors the vertical plot axis exactly. The horizontal
		// axis' far inset (its endMargin) is the band that carries the labels.
		for (info in this.axesInfo) {
			if (!info.isValueAxis()) {
				continue;
			}
			if (info.start == null) {
				info.start = new Point(0, 0);
			}
			if (firstXInfo != null) {
				info.start.x = firstXInfo.start.x + firstXInfo.length - firstXInfo.farTickMargin();
			} else {
				info.start.x = coordSystem.end.x - info.farTickMargin();
			}
			if (firstYInfo != null) {
				info.start.y = firstYInfo.start.y;
				info.length = firstYInfo.length;
				info.tickMargin = firstYInfo.tickMargin;
			} else {
				info.start.y = coordSystem.start.y;
				info.length = newHeight;
			}
		}

		for (info in this.axesInfo) {
			info.end = Trigonometry.positionEndpoint(info.start, info.rotation, info.length);
		}
	}
}
