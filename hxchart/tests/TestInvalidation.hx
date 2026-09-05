// Haxe unit tests for the invalidation flag model (Phase 2 reactivity).
package hxchart.tests;

import hxchart.core.chart.Invalidation;
import hxchart.core.chart.InvalidationFlag;
import hxchart.core.chart.InvalidationTools;
import utest.Assert;

class TestInvalidation extends utest.Test {
	public function testMarkAndAny() {
		var flags = new Invalidation();
		Assert.isFalse(flags.any(), "Fresh flags are empty");
		flags.mark(Style);
		Assert.isTrue(flags.style);
		Assert.isTrue(flags.any());
		Assert.isFalse(flags.data, "Other flags stay untouched");
	}

	public function testMarkAllAndClear() {
		var flags = new Invalidation();
		flags.markAll();
		Assert.isTrue(flags.any());
		flags.clear();
		Assert.isFalse(flags.any());
		Assert.isFalse(flags.data && flags.style && flags.axes && flags.layout && flags.legend);
	}

	public function testMerge() {
		var a = new Invalidation();
		a.mark(Data);
		var b = new Invalidation();
		b.mark(Legend);
		b.mark(Layout);
		a.merge(b);
		Assert.isTrue(a.data && a.legend && a.layout, "Merge adds every set flag");
		Assert.isFalse(a.style || a.axes, "Unset flags stay unset");
	}

	public function testCopyIsIndependent() {
		var original = new Invalidation();
		original.mark(Data);
		var copy = original.copy();
		copy.mark(Style);
		Assert.isTrue(original.data && !original.style, "Copy does not leak marks back");
		Assert.isTrue(copy.data && copy.style);
	}

	public function testToString() {
		var flags = new Invalidation();
		flags.mark(Data);
		flags.mark(Legend);
		Assert.equals("[data, legend]", flags.toString());
	}

	public function testNeedsData() {
		var flags = new Invalidation();
		Assert.isFalse(InvalidationTools.needsData(flags));

		flags.mark(Data);
		Assert.isTrue(InvalidationTools.needsData(flags), "Data dirt needs setData");

		flags = new Invalidation();
		flags.mark(Style);
		Assert.isTrue(InvalidationTools.needsData(flags), "Style dirt needs setData (styling is baked in)");

		flags = new Invalidation();
		flags.mark(Layout);
		Assert.isFalse(InvalidationTools.needsData(flags), "Layout dirt must not re-run setData");
		flags = new Invalidation();
		flags.mark(Axes);
		Assert.isFalse(InvalidationTools.needsData(flags), "Axes dirt must not re-run setData");
	}

	public function testNeedsPosition() {
		var flags = new Invalidation();
		flags.mark(Style);
		Assert.isFalse(InvalidationTools.needsPosition(flags), "Style dirt skips positioning");

		flags = new Invalidation();
		flags.mark(Data);
		Assert.isTrue(InvalidationTools.needsPosition(flags), "Data dirt repositions");

		flags = new Invalidation();
		flags.mark(Axes);
		Assert.isTrue(InvalidationTools.needsPosition(flags), "Axes dirt repositions");
	}

	public function testNeedsRender() {
		var flags = new Invalidation();
		Assert.isFalse(InvalidationTools.needsRender(flags));

		for (flag in [Data, Style, Axes, Layout, Legend]) {
			flags = new Invalidation();
			flags.mark(flag);
			Assert.isTrue(InvalidationTools.needsRender(flags), "Any change triggers a render");
		}
	}
}