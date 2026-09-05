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

class Bar<Tx, Ty> implements AxisLayer implements DataLayer<Tx, Ty> {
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
		final zeroIndex = axes.axesInfo[axisIndex].tickInfo.zeroIndex;

		var prevGroup:Array<BarDataRec<Tx, Ty>> = [];
		for (i => group in dataByGroup) {
			if (i > 0) {
				prevGroup = dataByGroup[i - 1];
			}
			for (dataRec in group) {
				if (useY) {
					calcVerticalBars(dataRec, prevGroup, spacePerTick, spacePerGroup, style, useY, ticksPerInfo, zeroIndex);
				} else {
					calcHorizontalBars(dataRec, prevGroup, spacePerTick, spacePerGroup, style, useY, ticksPerInfo, zeroIndex);
				}
			}
		}
	};

	function calcVerticalBars(dataRec:BarDataRec<Tx, Ty>, prevGroup:Array<BarDataRec<Tx, Ty>>, spacePerXTick:Float, spacePerGroupX:Float, style:TrailStyle,
			useY:Bool, ticksPerInfo:Array<Tick>, zeroIndex:Int) {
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
				yCoord = calcStackedBar(dataRec, prevGroup, useY, ticksPerInfo, zeroIndex);
			case [PositionOption.layered(v), false]: // positioning for 1st layered bar
				dataRec.width = spacePerGroupX;
				yCoord = calcLayeredBar(dataRec, useY, ticksPerInfo, zeroIndex);
			case [PositionOption.layered(v), true]: // positioning for other layered bars
				yCoord = calcLayeredBar(dataRec, useY, ticksPerInfo, zeroIndex);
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
				yCoord = calcStackedBar(dataRec, prevGroup, useY, ticksPerInfo, zeroIndex);
		}
		dataRec.coord = new Point(xCoord, yCoord);
	}

	function calcHorizontalBars(dataRec:BarDataRec<Tx, Ty>, prevGroup:Array<BarDataRec<Tx, Ty>>, spacePerYTick:Float, spacePerGroupY:Float, style:TrailStyle,
			useY:Bool, ticksPerInfo:Array<Tick>, zeroIndex:Int) {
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
				xCoord = calcStackedBar(dataRec, prevGroup, useY, ticksPerInfo, zeroIndex);
			case [PositionOption.layered(v), false]: // positioning for 1st layered bar
				dataRec.height = spacePerGroupY;
				xCoord = calcLayeredBar(dataRec, useY, ticksPerInfo, zeroIndex);
			case [PositionOption.layered(v), true]: // positioning for other layered bars
				xCoord = calcLayeredBar(dataRec, useY, ticksPerInfo, zeroIndex);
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
				xCoord = calcStackedBar(dataRec, prevGroup, useY, ticksPerInfo, zeroIndex);
		}
		dataRec.coord = new Point(xCoord, yCoord);
	}

	function calcStackedBar(dataRec:BarDataRec<Tx, Ty>, prevGroup:Array<BarDataRec<Tx, Ty>>, useY:Bool, ticksPerInfo:Array<Tick>, zeroIndex:Int) {
		var numericValue:Float = useY ? yAccess.toNumber(dataRec.values.y) : xAccess.toNumber(dataRec.values.x);

		var prevDataRec = if (useY) {
			prevGroup.filter(d -> {
				d.values.x == dataRec.values.x;
			});
		} else {
			prevGroup.filter(d -> {
				d.values.y == dataRec.values.y;
			});
		}
		dataRec.values.acc = numericValue;
		var coord = TrailCalcs.calcBarCoordinates(ticksPerInfo, numericValue, zeroIndex, useY);
		var tick = useY ? ticksPerInfo[zeroIndex].middlePos.y : ticksPerInfo[zeroIndex].middlePos.x;
		if (Math.isNaN(coord)) {
			coord = tick;
		}
		if (useY) {
			dataRec.height = coord - tick;
		} else {
			dataRec.width = coord - tick;
		}

		if (prevDataRec.length > 0) {
			var oldVal = prevDataRec[0].values.acc;
			dataRec.values.acc = numericValue + oldVal;
			var coordOld = TrailCalcs.calcBarCoordinates(ticksPerInfo, oldVal, zeroIndex, useY);
			if (Math.isNaN(coordOld)) {
				coordOld = tick;
			}
			coord = coordOld + (useY ? dataRec.height : dataRec.width);
		}
		return coord;
	}

	function calcLayeredBar(dataRec:BarDataRec<Tx, Ty>, useY:Bool, ticksPerInfo:Array<Tick>, zeroIndex:Int) {
		var numericValue:Float = useY ? yAccess.toNumber(dataRec.values.y) : xAccess.toNumber(dataRec.values.x);

		var coord = TrailCalcs.calcBarCoordinates(ticksPerInfo, numericValue, zeroIndex, useY);
		var tick = useY ? ticksPerInfo[zeroIndex].middlePos.y : ticksPerInfo[zeroIndex].middlePos.x;
		if (Math.isNaN(coord)) {
			coord = tick;
		}
		if (useY) {
			dataRec.height = coord - tick;
		} else {
			dataRec.width = coord - tick;
		}
		return coord;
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
}
