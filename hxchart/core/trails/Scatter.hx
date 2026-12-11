package hxchart.core.trails;

import hxchart.core.coordinates.TrailCalcs;
import hxchart.core.axis.AxisInfo;
import hxchart.core.styling.TrailStyle;
import hxchart.core.axis.Axis;
import hxchart.core.coordinates.CoordinateSystem;
import hxchart.core.tick.Tick;
import hxchart.core.optimization.OptimGrid;
import hxchart.core.optimization.Quadtree;
import hxchart.core.optimization.OptimizationType;
import hxchart.core.utils.Point;
import hxchart.core.data.DataLayer;
import hxchart.core.axis.AxisLayer;
import hxchart.core.interaction.HitTester;
import hxchart.core.interaction.PickResult;
import hxchart.core.styling.StyleValue;
import hxchart.core.data.ValueAccess.ValueAccess;
import hxchart.core.data.ValueAccess.ValueKind;
import hxchart.core.data.ValueAccess.ValueAccessFactory;

typedef ScatterDataPoint<Tx, Ty> = {
	coord:Point,
	values:{
		x:Tx, y:Ty
	},
	size:Float,
	alpha:Float,
	color:Int,
	borderAlpha:Float,
	borderColor:Int,
	borderThickness:Float,
	allowed:Bool
}

class Scatter<Tx, Ty> implements AxisLayer implements DataLayer<Tx, Ty> implements HitTester<Tx, Ty> {
	public var coordSystem:CoordinateSystem;
	public var axes:Axis;

	public var dataByGroup:Array<Array<ScatterDataPoint<Tx, Ty>>> = [];

	var dataSize:Int;

	var quadTree:Quadtree;
	var optimGrid:OptimGrid;
	var gridStep:Float = 1;
	var useOptimization:Bool;
	var keepHoverOn:Bool = false;

	@:allow(hxchart.tests)
	public var chartInfo:TrailInfo<Tx, Ty>;

	public var colorPalette:Array<Int>;

	var xAccess:ValueAccess<Tx>;
	var yAccess:ValueAccess<Ty>;

	public function new(chartInfo:TrailInfo<Tx, Ty>, axes:Axis, coordSystem:CoordinateSystem) {
		this.coordSystem = coordSystem;
		this.chartInfo = chartInfo;
		xAccess = ValueAccessFactory.fromAxisType(chartInfo.axisInfo[0].type);
		yAccess = ValueAccessFactory.fromAxisType(chartInfo.axisInfo[1].type);
		if (axes != null) {
			this.axes = axes;
		}
		if (chartInfo.optimizationInfo != null && chartInfo.optimizationInfo.reduceVia != null) {
			useOptimization = true;
			switch (chartInfo.optimizationInfo.reduceVia) {
				case OptimizationType.optimGrid:
					if (chartInfo.optimizationInfo.gridStep != null) {
						gridStep = chartInfo.optimizationInfo.gridStep;
					}
					optimGrid = new OptimGrid(coordSystem.end.x - coordSystem.start.x, coordSystem.end.y - coordSystem.start.y, gridStep);
				case OptimizationType.quadTree:
					quadTree = new Quadtree(new Region(0, coordSystem.end.x - coordSystem.start.x, 0, coordSystem.end.y - coordSystem.start.y));
			}
		}
	}

	public function validateChart() {
		setData(chartInfo.data, chartInfo.style);
		positionAxes(chartInfo.axisInfo, chartInfo.style);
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
		var x = newData.x;
		var y = newData.y;
		var groupsArr = newData.getGroups();
		var uniqueGroupsNum = 0;
		dataByGroup = [];
		for (key in style.groups.keys()) {
			uniqueGroupsNum++;
			dataByGroup.push([]);
		}

		for (i in 0...x.length) {
			var group = groupsArr[i];
			var groupIndex = style.groups.get(group);
			if (xAccess.kind == Numeric || xAccess.kind == Temporal) {
				maxX = Math.max(maxX, xAccess.toNumber(x[i]));
				minX = Math.min(minX, xAccess.toNumber(x[i]));
			}
			if (yAccess.kind == Numeric || yAccess.kind == Temporal) {
				maxY = Math.max(maxY, yAccess.toNumber(y[i]));
				minY = Math.min(minY, yAccess.toNumber(y[i]));
			}
			dataByGroup[groupIndex].push({
				coord: new Point(0, 0),
				values: {
					x: x[i],
					y: y[i]
				},
				size: 2,
				color: style.colorPalette[groupIndex],
				alpha: 1,
				borderColor: style.colorPalette[groupIndex],
				borderThickness: 1,
				borderAlpha: 1,
				allowed: false
			});
		}
		applySize(style.size, x.length, uniqueGroupsNum);
		applyAlpha(style.alpha, x.length, uniqueGroupsNum);

		if (style.borderStyle != null) {
			if (style.borderStyle.color != null) {
				switch (style.borderStyle.color) {
					case Global(color):
						for (group in dataByGroup) {
							for (dataPoint in group) {
								dataPoint.borderColor = color;
							}
						}
					case PerPoint(values):
						if (values.length == x.length) {
							var i = 0;
							for (group in dataByGroup) {
								for (dataPoint in group) {
									dataPoint.borderColor = values[i];
									i++;
								}
							}
						}
					case PerGroup(groupValues):
						for (i in 0...uniqueGroupsNum) {
							for (dataPoint in dataByGroup[i]) {
								dataPoint.borderColor = groupValues[i];
							}
						}
				}
			}

			if (style.borderStyle.alpha != null) {
				switch (style.borderStyle.alpha) {
					case Global(alpha):
						for (group in dataByGroup) {
							for (dataPoint in group) {
								dataPoint.borderAlpha = alpha;
							}
						}
					case PerPoint(values):
						if (values.length == x.length) {
							var i = 0;
							for (group in dataByGroup) {
								for (dataPoint in group) {
									dataPoint.borderAlpha = values[i];
									i++;
								}
							}
						}
					case PerGroup(groupValues):
						for (i in 0...uniqueGroupsNum) {
							for (dataPoint in dataByGroup[i]) {
								dataPoint.borderAlpha = groupValues[i];
							}
						}
				}
			}

			if (style.borderStyle.thickness != null) {
				switch (style.borderStyle.thickness) {
					case Global(thickness):
						for (group in dataByGroup) {
							for (dataPoint in group) {
								dataPoint.borderThickness = thickness;
							}
						}
					case PerPoint(values):
						for (group in dataByGroup) {
							for (dataPoint in group) {
								dataPoint.borderThickness = values[0];
							}
						}
					case PerGroup(groupValues):
						for (i in 0...uniqueGroupsNum) {
							for (dataPoint in dataByGroup[i]) {
								dataPoint.borderThickness = groupValues[i];
							}
						}
				}
			}
		}
	}

	function applySize(styleSize:StyleValue<Float>, length:Int, uniqueGroupsNum:Int) {
		if (styleSize == null) {
			return;
		}
		switch (styleSize) {
			case Global(size):
				for (group in dataByGroup) {
					for (dataPoint in group) {
						dataPoint.size = size;
					}
				}
			case PerPoint(values):
				if (values.length == length) {
					var i = 0;
					for (group in dataByGroup) {
						for (dataPoint in group) {
							dataPoint.size = values[i];
							i++;
						}
					}
				}
			case PerGroup(groupValues):
				for (i in 0...uniqueGroupsNum) {
					var groupSize = groupValues[i];
					for (dataPoint in dataByGroup[i]) {
						dataPoint.size = groupSize;
					}
				}
		}
	}

	function applyAlpha(dataAlpha:StyleValue<Float>, length:Int, uniqueGroupsNum:Int) {
		if (dataAlpha == null) {
			return;
		}
		switch (dataAlpha) {
			case Global(alpha):
				for (group in dataByGroup) {
					for (dataPoint in group) {
						dataPoint.alpha = alpha;
					}
				}
			case PerPoint(values):
				if (values.length == length) {
					var i = 0;
					for (group in dataByGroup) {
						for (dataPoint in group) {
							dataPoint.alpha = values[i];
							i++;
						}
					}
				}
			case PerGroup(groupValues):
				for (i in 0...uniqueGroupsNum) {
					var groupAlpha = groupValues[i];
					for (dataPoint in dataByGroup[i]) {
						dataPoint.alpha = groupAlpha;
					}
				}
		}
	}

	public function positionAxes(axisInfo:Array<AxisInfo>, style:TrailStyle) {
		if (axes != null) {
			axes.positionStartPoint();
			axes.setTicks(true);
			positionData(style);
			return;
		}
		axes = new Axis(axisInfo, coordSystem);
		axes.positionStartPoint();
		axes.setTicks(false);
		positionData(chartInfo.style);
	}

	public function positionData(style:TrailStyle) {
		positionCalls++;
		if (axes.ticksPerInfo[0].length == 0) {
			return;
		}

		// Coordinates + visibility: the values map linearly (extrapolating
		// outside the axis range); records whose position falls outside the
		// plot area are marked not-allowed - scatter points hide, line
		// polylines clip at the plot rect.
		for (group in dataByGroup) {
			for (dataPoint in group) {
				final x = calcXCoord(dataPoint.values.x, axes.ticksPerInfo[0]);
				final y = calcYCoord(dataPoint.values.y, axes.ticksPerInfo[1]);
				if (x == null || y == null) {
					dataPoint.allowed = false;
					continue;
				}
				dataPoint.coord = new Point(x, y);
				if (!useOptimization) {
					dataPoint.allowed = !isOffPlot(dataPoint.coord);
				}
			}
		}

				// Optimization (dedup) only considers records inside the plot area.
		if (useOptimization) {
			switch (chartInfo.optimizationInfo.reduceVia) {
				case OptimizationType.optimGrid:
					for (group in dataByGroup) {
						for (dataPoint in group) {
							if (isOffPlot(dataPoint.coord)) {
								continue;
							}
							var xRound = Math.round(dataPoint.coord.x * 1 / gridStep);
							var yRound = Math.round(dataPoint.coord.y * 1 / gridStep);
							if (xRound < optimGrid.grid.length) {
								if (yRound < optimGrid.grid[xRound].length) {
									if (!optimGrid.grid[xRound][yRound]) {
										optimGrid.grid[xRound][yRound] = true;
										dataPoint.allowed = true;
									}
								}
							}
						}
					}
				case OptimizationType.quadTree:
					for (group in dataByGroup) {
						for (dataPoint in group) {
							if (isOffPlot(dataPoint.coord)) {
								continue;
							}
							var xCoord = dataPoint.coord.x;
							var yCoord = dataPoint.coord.y;
							if (quadTree.search(new Region(xCoord - 2, xCoord + 2, yCoord - 2, yCoord + 2), []).length == 0) {
								quadTree.addPoint(new Point(xCoord, yCoord));
								dataPoint.allowed = true;
							}
						}
					}
			}
		}
	}

	function isOffPlot(coord:Point):Bool {
		// The plot area is the tick span per axis: the domain maps exactly onto
		// it (value-based tick positioning), so values outside the domain
		// extrapolate beyond it - including the label gutters, which must stay
		// empty.
		final xInfo = axes.axesInfo[0];
		final yInfo = axes.axesInfo[1];
		final xLow = xInfo.start.x + xInfo.tickMargin;
		final xHigh = xLow + (xInfo.length - 2 * xInfo.tickMargin);
		final yLow = yInfo.start.y + yInfo.tickMargin;
		final yHigh = yLow + (yInfo.length - 2 * yInfo.tickMargin);
		return coord.x < xLow || coord.x > xHigh || coord.y < yLow || coord.y > yHigh;
	}

	public function calcXCoord(xValue:Tx, ticks:Array<Tick>) {
		return switch (xAccess.kind) {
			case Categoric:
				var pos = TrailCalcs.getCategoricPosFromTick(xAccess.toLabel(xValue), ticks);
				if (pos == null) {
					null;
				} else {
					pos.x;
				}
			case Temporal:
				TrailCalcs.calcDateScatterCoordinates(ticks, xAccess.toDate(xValue), false);
			case Numeric:
				TrailCalcs.calcScatterCoordinates(ticks, xAccess.toNumber(xValue), false);
		}
	}

	public function calcYCoord(yValue:Ty, ticks:Array<Tick>) {
		return switch (yAccess.kind) {
			case Categoric:
				var pos = TrailCalcs.getCategoricPosFromTick(yAccess.toLabel(yValue), ticks);
				if (pos == null) {
					null;
				} else {
					pos.y;
				}
			case Temporal:
				TrailCalcs.calcDateScatterCoordinates(ticks, yAccess.toDate(yValue), true);
			case Numeric:
				TrailCalcs.calcScatterCoordinates(ticks, yAccess.toNumber(yValue), true);
		}
	}

	/**
	 * Values at fraction `t` (0 = rec1, 1 = rec2) of the segment between two
	 * records, for interpolated line hovers: numeric and temporal axes
	 * interpolate (dates via their timestamps), categorical axes keep the
	 * nearer record's value, since categories cannot be interpolated.
	 * Because the coord mapping is affine in the value, `t` from the segment
	 * projection is the same parameter in coord and value space.
	 */
	public function interpolateValues(rec1:ScatterDataPoint<Tx, Ty>, rec2:ScatterDataPoint<Tx, Ty>, t:Float):{x:Tx, y:Ty} {
		final x = xAccess.kind == Categoric
			? (t <= 0.5 ? rec1.values.x : rec2.values.x)
			: xAccess.fromNumber(xAccess.toNumber(rec1.values.x) + t * (xAccess.toNumber(rec2.values.x) - xAccess.toNumber(rec1.values.x)));
		final y = yAccess.kind == Categoric
			? (t <= 0.5 ? rec1.values.y : rec2.values.y)
			: yAccess.fromNumber(yAccess.toNumber(rec1.values.y) + t * (yAccess.toNumber(rec2.values.y) - yAccess.toNumber(rec1.values.y)));
		return {x: x, y: y};
	}

	/**
	 * Returns the allowed point nearest to `corePoint` whose pixel radius
	 * (point size + border, scaled into core units) contains it.
	 */
	public function pick(corePoint:Point, corePerPixel:Float):Null<PickResult<Tx, Ty>> {
		var best:Null<PickResult<Tx, Ty>> = null;
		var bestDist = Math.POSITIVE_INFINITY;
		for (i => group in dataByGroup) {
			for (j => dataPoint in group) {
				if (!dataPoint.allowed) {
					continue;
				}
				final radius = (dataPoint.size + dataPoint.borderThickness) * corePerPixel;
				final dx = dataPoint.coord.x - corePoint.x;
				final dy = dataPoint.coord.y - corePoint.y;
				final distSq = dx * dx + dy * dy;
				if (distSq <= radius * radius && distSq < bestDist) {
					bestDist = distSq;
					best = {
						trailId: chartInfo.id,
						pointIndex: j,
						groupIndex: i,
						group: TrailStyleTools.groupNameFor(chartInfo.style.groups, i),
						values: {x: dataPoint.values.x, y: dataPoint.values.y},
						color: dataPoint.color,
						alpha: dataPoint.alpha,
						size: dataPoint.size,
						borderThickness: dataPoint.borderThickness,
						corePoint: dataPoint.coord
					};
				}
			}
		}
		return best;
	}
}
