package hxchart.core.trails;

import hxchart.core.tick.Tick;
import hxchart.core.axis.AxisInfo;
import hxchart.core.styling.PositionOptions.PositionOption;
import hxchart.core.styling.TrailStyle;
import hxchart.core.axis.Axis;
import haxe.Exception;
import hxchart.core.utils.Point;
import hxchart.core.coordinates.CoordinateSystem;
import hxchart.core.data.DataLayer;
import hxchart.core.axis.AxisLayer;
import hxchart.core.coordinates.TrailCalcs;
import hxchart.core.interaction.HitTester;
import hxchart.core.interaction.PickResult;
import hxchart.core.styling.StyleValue;
import hxchart.core.data.ValueAccess.ValueAccess;
import hxchart.core.data.ValueAccess.ValueKind;
import hxchart.core.data.ValueAccess.ValueAccessFactory;

using hxchart.core.utils.ArrayTools;
using Lambda;

typedef BarDataRec<Tx, Ty> = {
	coord:Point,
	width:Float,
	height:Float,
	values:{
		x:Tx, y:Ty, ?acc:Float
	},
	borderAlpha:Float,
	borderColor:Int,
	borderWidth:Float,
	color:Int,
	alpha:Float,
	allowed:Bool
}

class Bar<Tx, Ty> implements AxisLayer implements DataLayer<Tx, Ty> implements HitTester<Tx, Ty> {
	public var coordSystem:CoordinateSystem;

	public var colors:Array<Int>;
	public var axes:Axis;

	public var trailInfo:TrailInfo<Tx, Ty>;

	public var dataByGroup:Array<Array<BarDataRec<Tx, Ty>>> = [];

	var xAccess:ValueAccess<Tx>;
	var yAccess:ValueAccess<Ty>;
	var dataN:Int = 0;

	public function new(trailInfo:TrailInfo<Tx, Ty>, axes:Axis, coordSystem:CoordinateSystem) {
		if (trailInfo.axisInfo[0].type == linear && trailInfo.axisInfo[1].type == linear) {
			throw new Exception("It is not possible to use two 'linear' axes for a bar-chart. Please change one of them to 'categorical'.");
		}
		if (trailInfo.axisInfo[0].type == categorical && trailInfo.axisInfo[1].type == categorical) {
			throw new Exception("It is not possible to use two 'categorical' axes for a bar-chart. Please change one of them to 'linear'.");
		}

		xAccess = ValueAccessFactory.fromAxisType(trailInfo.axisInfo[0].type);
		yAccess = ValueAccessFactory.fromAxisType(trailInfo.axisInfo[1].type);

		this.coordSystem = coordSystem;

		if (axes != null) {
			this.axes = axes;
		}
		this.trailInfo = trailInfo;
	}

	public function validateChart() {
		setData(trailInfo.data, trailInfo.style);
		positionAxes(trailInfo.axisInfo, trailInfo.style);
	}

	@:allow(hxchart.tests)
	var minX:Float = Math.POSITIVE_INFINITY;
	@:allow(hxchart.tests)
	var maxX:Float = Math.NEGATIVE_INFINITY;
	@:allow(hxchart.tests)
	var minY:Float = Math.POSITIVE_INFINITY;
	@:allow(hxchart.tests)
	var maxY:Float = Math.NEGATIVE_INFINITY;

	/** Number of times `setData` ran; used by reactivity tests. */
	@:allow(hxchart.tests)
	public var setDataCalls:Int = 0;

	/** Number of times `positionData` ran; used by reactivity tests. */
	@:allow(hxchart.tests)
	public var positionCalls:Int = 0;

	public function setData(newData:TrailData<Tx, Ty>, style:TrailStyle) {
		setDataCalls++;
		colors = [];
		dataByGroup = [];

		var x = newData.x;
		var y = newData.y;
		var groupsArr = newData.getGroups();
		var uniqueGroupsNum = 0;
		for (key in style.groups.keys()) {
			uniqueGroupsNum++;
			dataByGroup.push([]);
		}

		for (i in 0...x.length) {
			dataN++;
			var group = groupsArr[i];
			var groupIndex = style.groups.get(group);
			if (xAccess.kind == Numeric) {
				maxX = Math.max(maxX, xAccess.toNumber(x[i]));
				minX = Math.min(minX, xAccess.toNumber(x[i]));
			} else {
				maxY = Math.max(maxY, yAccess.toNumber(y[i]));
				minY = Math.min(minY, yAccess.toNumber(y[i]));
			}
			dataByGroup[groupIndex].push({
				coord: new Point(0, 0),
				width: 0,
				height: 0,
				values: {
					x: x[i],
					y: y[i],
					acc: xAccess.kind == Categoric ? yAccess.toNumber(y[i]) : xAccess.toNumber(x[i])
				},
				alpha: 1,
				borderAlpha: 1,
				borderColor: 0x000000,
				borderWidth: 1,
				color: style.colorPalette[groupIndex],
				allowed: true
			});
		}

		if (style.alpha != null) {
			switch (style.alpha) {
				case Global(alpha):
					for (group in dataByGroup) {
						for (dataRec in group) {
							dataRec.alpha = alpha;
						}
					}
				case PerPoint(values):
					if (values.length == x.length) {
						var i = 0;
						for (group in dataByGroup) {
							for (dataRec in group) {
								dataRec.alpha = values[i];
								i++;
							}
						}
					}
				case PerGroup(groupValues):
					for (i in 0...uniqueGroupsNum) {
						var groupAlpha = groupValues[i];
						for (dataRec in dataByGroup[i]) {
							dataRec.alpha = groupAlpha;
						}
					}
			}
		}

		if (style.borderStyle != null) {
			if (style.borderStyle.color != null) {
				switch (style.borderStyle.color) {
					case Global(color):
						for (group in dataByGroup) {
							for (dataRec in group) {
								dataRec.borderColor = color;
							}
						}
					case PerPoint(values):
						if (values.length == x.length) {
							var i = 0;
							for (group in dataByGroup) {
								for (dataRec in group) {
									dataRec.borderColor = values[i];
									i++;
								}
							}
						}
					case PerGroup(groupValues):
						for (i in 0...uniqueGroupsNum) {
							for (dataRec in dataByGroup[i]) {
								dataRec.borderColor = groupValues[i];
							}
						}
				}
			}

			if (style.borderStyle.alpha != null) {
				switch (style.borderStyle.alpha) {
					case Global(alpha):
						for (group in dataByGroup) {
							for (dataRec in group) {
								dataRec.borderAlpha = alpha;
							}
						}
					case PerPoint(values):
						if (values.length == x.length) {
							var i = 0;
							for (group in dataByGroup) {
								for (dataRec in group) {
									dataRec.borderAlpha = values[i];
									i++;
								}
							}
						}
					case PerGroup(groupValues):
						for (i in 0...uniqueGroupsNum) {
							for (dataRec in dataByGroup[i]) {
								dataRec.borderAlpha = groupValues[i];
							}
						}
				}
			}

			if (style.borderStyle.thickness != null) {
				switch (style.borderStyle.thickness) {
					case Global(thickness):
						for (group in dataByGroup) {
							for (dataRec in group) {
								dataRec.borderWidth = thickness;
							}
						}
					case PerPoint(values):
						if (values.length == x.length) {
							var i = 0;
							for (group in dataByGroup) {
								for (dataRec in group) {
									dataRec.borderWidth = values[i];
									i++;
								}
							}
						}
					case PerGroup(groupValues):
						for (i in 0...uniqueGroupsNum) {
							for (dataRec in dataByGroup[i]) {
								dataRec.borderWidth = groupValues[i];
							}
						}
				}
			}
		}
	};

	public function positionData(style:TrailStyle):Void {
		positionCalls++;
		var useableWidth = axes.ticksPerInfo[0][axes.ticksPerInfo[0].length - 1].middlePos.x - axes.ticksPerInfo[0][0].middlePos.x;
		var useableHeight = axes.ticksPerInfo[1][axes.ticksPerInfo[1].length - 1].middlePos.y - axes.ticksPerInfo[1][0].middlePos.y;
		var spacePerXTick = (useableWidth / (axes.ticksPerInfo[0].length - 1)) * 2 / 3;
		var spacePerYTick = (useableHeight / (axes.ticksPerInfo[1].length - 1)) * 2 / 3;

		final useY:Bool = xAccess.kind == Categoric;
		var spacePerTick = useY ? spacePerXTick : spacePerYTick;
		var spacePerGroup = spacePerTick / dataByGroup.length;

		var maxGroupValues = dataByGroup.map(g -> g.length).fold((item, result) -> Math.max(item, result), 0);
		var maxGroup = dataByGroup.filter(g -> g.length == maxGroupValues)[0];

		for (group in dataByGroup) {
			if (group.length == maxGroupValues) {
				continue;
			}
			if (useY) {
				for (dataRec in maxGroup) {
					var dataRecInGroup = group.filter(d -> {
						return d.values.x == dataRec.values.x;
					});
					if (dataRecInGroup.length > 0) {
						continue;
					}
					group.push({
						coord: new Point(0, 0),
						width: 0,
						height: 0,
						values: {
							x: dataRec.values.x,
							y: yAccess.zero(),
							acc: 0
						},
						alpha: 1,
						borderAlpha: 1,
						borderColor: 0x000000,
						borderWidth: 1,
						color: 0x000000,
						allowed: false
					});
				}
			} else {
				for (dataRec in maxGroup) {
					var dataRecInGroup = group.filter(d -> {
						return d.values.y == dataRec.values.y;
					});
					if (dataRecInGroup.length > 0) {
						continue;
					}
					group.push({
						coord: new Point(0, 0),
						width: 0,
						height: 0,
						values: {
							y: dataRec.values.y,
							x: xAccess.zero(),
							acc: 0
						},
						alpha: 1,
						borderAlpha: 1,
						borderColor: 0x000000,
						borderWidth: 1,
						color: 0x000000,
						allowed: false
					});
				}
			}
		}

		final axisIndex:Int = useY ? 1 : 0;
		final ticksPerInfo = axes.ticksPerInfo[axisIndex];

		var prevGroup:Array<BarDataRec<Tx, Ty>> = [];
		for (i => group in dataByGroup) {
			if (i > 0) {
				prevGroup = dataByGroup[i - 1];
			}
			for (dataRec in group) {
				if (useY) {
					calcVerticalBars(dataRec, i, prevGroup, spacePerTick, spacePerGroup, style, useY, ticksPerInfo);
				} else {
					calcHorizontalBars(dataRec, i, prevGroup, spacePerTick, spacePerGroup, style, useY, ticksPerInfo);
				}
			}
		}
	};

	function calcVerticalBars(dataRec:BarDataRec<Tx, Ty>, groupIndex:Int, prevGroup:Array<BarDataRec<Tx, Ty>>, spacePerXTick:Float, spacePerGroupX:Float,
			style:TrailStyle, useY:Bool, ticksPerInfo:Array<Tick>) {
		var tick = axes.ticksPerInfo[0].filter(x -> {
			return x.text == xAccess.toLabel(dataRec.values.x);
		})[0];
		var xCoord = tick.middlePos.x - (spacePerXTick / 2);
		var yCoord = tick.middlePos.y;
		dataRec.width = spacePerXTick;
		// `positionOption` is optional: a missing option must default to stacked
		// here, since pattern matching a null value against an enum constructor
		// crashes before the catch-all case is reached.
		final positionOption = style.positionOption == null ? PositionOption.stacked : style.positionOption;
		switch ([positionOption, prevGroup.length > 0]) {
			case [PositionOption.stacked, true]:
				yCoord = calcStackedBar(dataRec, groupIndex, prevGroup, useY, ticksPerInfo);
			case [PositionOption.layered(v), false]: // positioning for 1st layered bar
				dataRec.width = spacePerGroupX;
				yCoord = calcLayeredBar(dataRec, useY, ticksPerInfo);
			case [PositionOption.layered(v), true]: // positioning for other layered bars
				yCoord = calcLayeredBar(dataRec, useY, ticksPerInfo);
				dataRec.width = spacePerGroupX;
				var prevDataRec = prevGroup.filter(d -> {
					d.values.x == dataRec.values.x;
				})[0];
				if (v >= 1) {
					v = 1;
				} else if (v <= 0) {
					v = 0;
				}
				xCoord = prevDataRec.coord.x + spacePerGroupX * v;
			case _: // default to stacked
				yCoord = calcStackedBar(dataRec, groupIndex, prevGroup, useY, ticksPerInfo);
		}
		dataRec.coord = new Point(xCoord, yCoord);
	}

	function calcHorizontalBars(dataRec:BarDataRec<Tx, Ty>, groupIndex:Int, prevGroup:Array<BarDataRec<Tx, Ty>>, spacePerYTick:Float, spacePerGroupY:Float,
			style:TrailStyle, useY:Bool, ticksPerInfo:Array<Tick>) {
		var tick = axes.ticksPerInfo[1].filter(x -> {
			return x.text == yAccess.toLabel(dataRec.values.y);
		})[0];
		var xCoord = tick.middlePos.x;
		var yCoord = tick.middlePos.y - (spacePerYTick / 2);
		dataRec.height = spacePerYTick;
		// `positionOption` is optional: a missing option must default to stacked
		// here, since pattern matching a null value against an enum constructor
		// crashes before the catch-all case is reached.
		final positionOption = style.positionOption == null ? PositionOption.stacked : style.positionOption;
		switch ([positionOption, prevGroup.length > 0]) {
			case [PositionOption.stacked, true]:
				xCoord = calcStackedBar(dataRec, groupIndex, prevGroup, useY, ticksPerInfo);
			case [PositionOption.layered(v), false]: // positioning for 1st layered bar
				dataRec.height = spacePerGroupY;
				xCoord = calcLayeredBar(dataRec, useY, ticksPerInfo);
			case [PositionOption.layered(v), true]: // positioning for other layered bars
				xCoord = calcLayeredBar(dataRec, useY, ticksPerInfo);
				dataRec.height = spacePerGroupY;
				var prevDataRec = prevGroup.filter(d -> {
					d.values.y == dataRec.values.y;
				})[0];
				if (v >= 1) {
					v = 1;
				} else if (v <= 0) {
					v = 0;
				}
				yCoord = prevDataRec.coord.y + spacePerGroupY * v;
			case _: // default to stacked
				xCoord = calcStackedBar(dataRec, groupIndex, prevGroup, useY, ticksPerInfo);
		}
		dataRec.coord = new Point(xCoord, yCoord);
	}

	function calcStackedBar(dataRec:BarDataRec<Tx, Ty>, groupIndex:Int, prevGroup:Array<BarDataRec<Tx, Ty>>, useY:Bool, ticksPerInfo:Array<Tick>) {
		var numericValue:Float = useY ? yAccess.toNumber(dataRec.values.y) : xAccess.toNumber(dataRec.values.x);

		// Mixed-sign stacking: positive values accumulate upward from the zero
		// line, negative values downward; each side keeps its own running sum
		// for the category across the previous groups.
		var base:Float = 0;
		for (g in 0...groupIndex) {
			for (rec in dataByGroup[g]) {
				final sameCategory = useY ? rec.values.x == dataRec.values.x : rec.values.y == dataRec.values.y;
				if (!sameCategory) {
					continue;
				}
				final v = useY ? yAccess.toNumber(rec.values.y) : xAccess.toNumber(rec.values.x);
				if ((numericValue < 0 && v < 0) || (numericValue >= 0 && v >= 0)) {
					base += v;
				}
			}
		}
		dataRec.values.acc = base + numericValue;

		// Clip the segment into the plot area: the zero line and stacked sums
		// can lie outside a zoomed domain, and the bar must not extend past
		// the axis region.
		final posFirst = useY ? ticksPerInfo[0].middlePos.y : ticksPerInfo[0].middlePos.x;
		final posLast = useY ? ticksPerInfo[ticksPerInfo.length - 1].middlePos.y : ticksPerInfo[ticksPerInfo.length - 1].middlePos.x;
		final posLow = Math.min(posFirst, posLast);
		final posHigh = Math.max(posFirst, posLast);
		final posBase = clampToPlot(TrailCalcs.calcBarCoordinates(ticksPerInfo, base, useY), posLow, posHigh);
		final posAcc = clampToPlot(TrailCalcs.calcBarCoordinates(ticksPerInfo, base + numericValue, useY), posLow, posHigh);
		if (useY) {
			dataRec.height = Math.abs(posAcc - posBase);
			return Math.max(posBase, posAcc);
		}
		dataRec.width = Math.abs(posAcc - posBase);
		return Math.max(posBase, posAcc);
	}

	static function clampToPlot(value:Float, low:Float, high:Float):Float {
		return value < low ? low : (value > high ? high : value);
	}

	function calcLayeredBar(dataRec:BarDataRec<Tx, Ty>, useY:Bool, ticksPerInfo:Array<Tick>) {
		var numericValue:Float = useY ? yAccess.toNumber(dataRec.values.y) : xAccess.toNumber(dataRec.values.x);

		final posFirst = useY ? ticksPerInfo[0].middlePos.y : ticksPerInfo[0].middlePos.x;
		final posLast = useY ? ticksPerInfo[ticksPerInfo.length - 1].middlePos.y : ticksPerInfo[ticksPerInfo.length - 1].middlePos.x;
		final posLow = Math.min(posFirst, posLast);
		final posHigh = Math.max(posFirst, posLast);
		final posZero = clampToPlot(TrailCalcs.calcBarCoordinates(ticksPerInfo, 0, useY), posLow, posHigh);
		final posValue = clampToPlot(TrailCalcs.calcBarCoordinates(ticksPerInfo, numericValue, useY), posLow, posHigh);
		if (useY) {
			dataRec.height = Math.abs(posValue - posZero);
			return Math.max(posZero, posValue);
		}
		dataRec.width = Math.abs(posValue - posZero);
		return Math.max(posZero, posValue);
	}

	public function positionAxes(axisInfo:Array<AxisInfo>, style:TrailStyle):Void {
		if (axes != null) {
			axes.positionStartPoint();
			axes.setTicks(true);
			positionData(style);
			return;
		}
		axes = new Axis(axisInfo, coordSystem);
		axes.positionStartPoint();
		axes.setTicks(false);
		positionData(style);
	};

	/**
	 * Returns the bar whose core-space rectangle contains `corePoint`. Bar
	 * records use `coord` as the bottom-left corner with `width`/`height`
	 * extending right/up, in both orientations.
	 */
	public function pick(corePoint:Point, corePerPixel:Float):Null<PickResult<Tx, Ty>> {
		final useY = xAccess.kind == Categoric; // vertical bars
		for (i => group in dataByGroup) {
			for (j => dataRec in group) {
				if (!dataRec.allowed) {
					continue;
				}
				// Bars extend BACK from the recorded coord toward the zero line:
				// vertical bars downward from coord.y, horizontal bars leftward
				// from coord.x. Normalized, since negative values produce
				// negative widths/heights.
				var xMin = dataRec.coord.x;
				var xMax = dataRec.coord.x + dataRec.width;
				var yMin = dataRec.coord.y;
				var yMax = dataRec.coord.y + dataRec.height;
				if (useY) {
					yMin = dataRec.coord.y - dataRec.height;
					yMax = dataRec.coord.y;
				} else {
					xMin = dataRec.coord.x - dataRec.width;
					xMax = dataRec.coord.x;
				}
				if (xMax < xMin) {
					final tmp = xMin;
					xMin = xMax;
					xMax = tmp;
				}
				if (yMax < yMin) {
					final tmp = yMin;
					yMin = yMax;
					yMax = tmp;
				}
				final inside = corePoint.x >= xMin && corePoint.x <= xMax && corePoint.y >= yMin && corePoint.y <= yMax;
				if (inside) {
					return {
						trailId: trailInfo.id,
						pointIndex: j,
						groupIndex: i,
						group: TrailStyleTools.groupNameFor(trailInfo.style.groups, i),
						values: {x: dataRec.values.x, y: dataRec.values.y},
						color: dataRec.color,
						alpha: dataRec.alpha,
						size: null,
						borderThickness: dataRec.borderWidth,
						corePoint: dataRec.coord
					};
				}
			}
		}
		return null;
	}
}
