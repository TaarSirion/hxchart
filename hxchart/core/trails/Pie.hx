package hxchart.core.trails;

import hxchart.core.utils.Trigonometry;
import hxchart.core.utils.Point;
import hxchart.core.styling.TrailStyle;
import hxchart.core.styling.StyleValue;
import hxchart.core.interaction.HitTester;
import hxchart.core.interaction.PickResult;
import haxe.Exception;
import hxchart.core.data.ValueAccess;
import hxchart.core.coordinates.CoordinateSystem;
import hxchart.core.data.DataLayer;

typedef PieData<Tx, Ty> = {
	values:{
		x:Tx, y:Ty
	},
	segments:Array<ArcSegment>,
	startAngle:Float,
	endAngle:Float,
	alpha:Float,
	color:Int,
	borderAlpha:Float,
	borderColor:Int,
	borderThickness:Float,
	allowed:Bool
}

class Pie<Tx, Ty> implements DataLayer<Tx, Ty> implements HitTester<Tx, Ty> {
	public var coordSystem:CoordinateSystem;

	public var colors:Array<Int>;

	public var trailInfo:TrailInfo<Tx, Ty>;

	public var dataByGroup:Array<Array<PieData<Tx, Ty>>> = [];

	/** Center and radius of the pie in core coordinates, set by `positionData`. */
	var pieCenter:Point;
	var pieRadius:Float = 0;

	var xAccess:ValueAccess<Tx>;
	var yAccess:ValueAccess<Ty>;

	var sumAllPoints:Float = 0;
	var sumPerGroup:Array<Float> = [];

	public function new(trailInfo:TrailInfo<Tx, Ty>, coordSystem:CoordinateSystem) {
		xAccess = ValueAccessFactory.fromAxisType(trailInfo.axisInfo[0].type);
		yAccess = ValueAccessFactory.fromAxisType(trailInfo.axisInfo[1].type);

		this.coordSystem = coordSystem;

		this.trailInfo = trailInfo;
	}

	/**
	 * Effective groups of a pie trail: a pie has no axes to anchor its
	 * categories, so every slice is a category of its own. When the data does
	 * not define multiple groups, one group per distinct slice label is
	 * synthesized (in order of first appearance), keeping the legend, the color
	 * palette and the slice grouping consistent. Data with multiple groups is
	 * returned unchanged.
	 *
	 * The label of a slice comes from the axis that does not hold the values
	 * (the non-numeric one), falling back to the y values.
	 */
	public static function effectiveGroups<Tx, Ty>(data:TrailData<Tx, Ty>):Array<String> {
		final groups = data.getGroups();
		final distinct:Array<String> = [];
		for (group in groups) {
			if (!distinct.contains(group)) {
				distinct.push(group);
			}
		}
		if (distinct.length > 1) {
			return groups;
		}
		final labelValues:Array<Dynamic> = data.x != null && data.x.length > 0 && Std.isOfType(data.x[0], String) ? data.x : data.y;
		final sliceGroups:Array<String> = [];
		if (labelValues == null) {
			return sliceGroups;
		}
		for (i in 0...labelValues.length) {
			sliceGroups.push(labelValues[i] == null ? "" : Std.string(labelValues[i]));
		}
		return sliceGroups;
	}

	public function validateChart() {
		setData(trailInfo.data, trailInfo.style);
		positionData(trailInfo.style);
	}

	/** Number of times `setData` ran; used by reactivity tests. */
	@:allow(hxchart.tests)
	public var setDataCalls:Int = 0;

	/** Number of times `positionData` ran; used by reactivity tests. */
	@:allow(hxchart.tests)
	public var positionCalls:Int = 0;

	public function setData(newData:TrailData<Tx, Ty>, style:TrailStyle):Void {
		setDataCalls++;
		colors = [];
		dataByGroup = [];
		sumPerGroup = [];
		var x = newData.x;
		var y = newData.y;
		// A pie has no axes to anchor its categories: every slice is a category
		// of its own, so grouping and coloring are based on the effective groups
		// (one per slice label, unless the data defines multiple groups).
		var groupsArr = effectiveGroups(newData);
		var uniqueGroupsNum = 0;

		var groupIndices:Map<String, Int> = new Map();
		for (group in groupsArr) {
			if (!groupIndices.exists(group)) {
				groupIndices.set(group, uniqueGroupsNum);
				uniqueGroupsNum++;
				dataByGroup.push([]);
				sumPerGroup.push(0);
			}
		}

		sumAllPoints = 0;
		for (i in 0...x.length) {
			var groupIndex = groupIndices.get(groupsArr[i]);

			if (xAccess.kind == Numeric) {
				sumAllPoints += xAccess.toNumber(x[i]);
				sumPerGroup[groupIndex] += xAccess.toNumber(x[i]);
			} else {
				sumAllPoints += yAccess.toNumber(y[i]);
				sumPerGroup[groupIndex] += yAccess.toNumber(y[i]);
			}
			dataByGroup[groupIndex].push({
				values: {
					x: x[i],
					y: y[i]
				},
				segments: [],
				alpha: 1,
				borderAlpha: 1,
				borderColor: 0x000000,
				color: style.colorPalette[groupIndex],
				allowed: true,
				borderThickness: 1,
				endAngle: 0,
				startAngle: 0
			});
		}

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
						if (values.length == x.length) {
							var i = 0;
							for (group in dataByGroup) {
								for (dataPoint in group) {
									dataPoint.borderThickness = values[i];
									i++;
								}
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
					final groupAlpha = groupValues[i];
					for (dataPoint in dataByGroup[i]) {
						dataPoint.alpha = groupAlpha;
					}
				}
		}
	}

	public function positionData(style:TrailStyle):Void {
		positionCalls++;
		final centerX = (coordSystem.end.x - coordSystem.start.x) / 2;
		final centerY = (coordSystem.end.y - coordSystem.start.y) / 2;
		final center = new Point(centerX, centerY);

		final radius = Math.min(centerX, centerY);

		// Kept for hit testing (wedge picks).
		pieCenter = center;
		pieRadius = radius;

		// All slices share one pie, so the angles accumulate across all groups.
		var lastAngle:Float = 0;
		for (group in dataByGroup) {
			for (dataPoint in group) {
				final sweepAngle:Float = ((xAccess.kind == Numeric ? xAccess.toNumber(dataPoint.values.x) : yAccess.toNumber(dataPoint.values.y)) / sumAllPoints) * 360; // angle in degrees
				dataPoint.startAngle = lastAngle;
				dataPoint.endAngle = lastAngle + sweepAngle;
				dataPoint.segments = Trigonometry.calculateArc(dataPoint.startAngle, dataPoint.endAngle, center, radius);
				lastAngle = dataPoint.endAngle;
			}
		}
	}

	/**
	 * Core-space anchor of a slice: the middle of the wedge at half radius.
	 */
	public function sliceAnchor(groupIndex:Int, pointIndex:Int):Point {
		if (pieCenter == null) {
			return new Point(0, 0);
		}
		final group = dataByGroup[groupIndex];
		if (group == null || group[pointIndex] == null) {
			return new Point(pieCenter.x, pieCenter.y);
		}
		final dataPoint = group[pointIndex];
		final midAngle = (dataPoint.startAngle + dataPoint.endAngle) / 2 * Math.PI / 180;
		return new Point(pieCenter.x + Math.cos(midAngle) * pieRadius / 2, pieCenter.y + Math.sin(midAngle) * pieRadius / 2);
	}

	/**
	 * Returns the slice whose wedge contains `corePoint`, or null when the
	 * point lies outside the pie circle.
	 */
	public function pick(corePoint:Point, corePerPixel:Float):Null<PickResult<Tx, Ty>> {
		if (pieCenter == null) {
			return null;
		}
		final dx = corePoint.x - pieCenter.x;
		final dy = corePoint.y - pieCenter.y;
		if (dx * dx + dy * dy > pieRadius * pieRadius) {
			return null;
		}
		var angle = Math.atan2(dy, dx) * 180 / Math.PI;
		if (angle < 0) {
			angle += 360;
		}
		for (i => group in dataByGroup) {
			for (j => dataPoint in group) {
				if (!dataPoint.allowed) {
					continue;
				}
				if (angle >= dataPoint.startAngle && angle < dataPoint.endAngle) {
					final anchor = sliceAnchor(i, j);
					return {
						traceId: trailInfo.id,
						pointIndex: j,
						groupIndex: i,
						group: TrailStyleTools.groupNameFor(trailInfo.style.groups, i),
						values: {x: dataPoint.values.x, y: dataPoint.values.y},
						color: dataPoint.color,
						alpha: dataPoint.alpha,
						size: null,
						borderThickness: dataPoint.borderThickness,
						corePoint: anchor
					};
				}
			}
		}
		return null;
	}
}
