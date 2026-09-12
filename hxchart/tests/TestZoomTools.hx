// Haxe unit tests for zoom domain math.
package hxchart.tests;

import hxchart.core.interaction.ZoomTools;
import utest.Assert;

class TestZoomTools extends utest.Test {
	public function testNewDomainZoomInAroundCenter() {
		// Zoom in by half around the middle: span shrinks to 25..75.
		final domain = ZoomTools.newDomain(0, 100, 50, 0.5);
		Assert.floatEquals(25, domain.min);
		Assert.floatEquals(75, domain.max);
	}

	public function testNewDomainZoomOutAroundCenter() {
		final domain = ZoomTools.newDomain(25, 75, 50, 2);
		Assert.floatEquals(0, domain.min);
		Assert.floatEquals(100, domain.max);
	}

	public function testNewDomainAnchorOffCenter() {
		// Zooming around the minimum keeps the minimum fixed.
		final domain = ZoomTools.newDomain(0, 100, 0, 0.5);
		Assert.floatEquals(0, domain.min);
		Assert.floatEquals(50, domain.max);
	}

	public function testPanDomain() {
		final domain = ZoomTools.panDomain(10, 20, 5);
		Assert.floatEquals(15, domain.min);
		Assert.floatEquals(25, domain.max);
	}

	// --- Clamps (rules 1-3) ---

	public function testClampZoom_BoundedByOriginalDomain() {
		// Zooming out past the original domain on both sides: the default view
		// is the floor.
		final domain = ZoomTools.clampZoom(-50, 150, 0, 100, 0.0001);
		Assert.floatEquals(0, domain.min);
		Assert.floatEquals(100, domain.max);
	}

	public function testClampZoom_OneSideClamped() {
		// Zooming out past the left edge only: the right edge grows freely.
		final domain = ZoomTools.clampZoom(-10, 60, 0, 100, 0.0001);
		Assert.floatEquals(0, domain.min);
		Assert.floatEquals(60, domain.max);
	}

	public function testClampZoom_InsideOriginalUnchanged() {
		final domain = ZoomTools.clampZoom(20, 40, 0, 100, 0.0001);
		Assert.floatEquals(20, domain.min);
		Assert.floatEquals(40, domain.max);
	}

	public function testClampZoom_MinSpanGuard() {
		// A span below the minimal span: raised to the minimal span around the
		// midpoint, then shifted back inside the original domain.
		final domain = ZoomTools.clampZoom(49.9997, 50.0003, 0, 100, 0.001);
		Assert.floatEquals(0.001, domain.max - domain.min, 0.00001);
		Assert.isTrue(domain.min >= 0 && domain.max <= 100);
	}

	// --- Overshoot: zoom/pan may go slightly past the default view ---

	public function testClampZoom_Overshoot() {
		// Zooming out 5% past the original domain on both sides is allowed;
		// beyond the overshoot bound it clamps.
		final domain = ZoomTools.clampZoom(-4.5, 104.5, 0, 100, 0.0001, 0.05);
		Assert.floatEquals(-4.5, domain.min);
		Assert.floatEquals(104.5, domain.max);
		final clamped = ZoomTools.clampZoom(-10, 110, 0, 100, 0.0001, 0.05);
		Assert.floatEquals(-5, clamped.min);
		Assert.floatEquals(105, clamped.max);
		// Zooming inside the original domain is unaffected.
		final inner = ZoomTools.clampZoom(20, 40, 0, 100, 0.0001, 0.05);
		Assert.floatEquals(20, inner.min);
		Assert.floatEquals(40, inner.max);
	}

	public function testClampPan_Overshoot() {
		// A pan may shift the window up to 5% beyond the original domain.
		final domain = ZoomTools.clampPan(-7, -4, 0, 100, 0.05);
		Assert.floatEquals(-5, domain.min);
		Assert.floatEquals(-2, domain.max);
		final clamped = ZoomTools.clampPan(-20, -17, 0, 100, 0.05);
		Assert.floatEquals(-5, clamped.min);
		Assert.floatEquals(-2, clamped.max);
		// Inside the original domain nothing changes.
		final inner = ZoomTools.clampPan(20, 60, 0, 100, 0.05);
		Assert.floatEquals(20, inner.min);
		Assert.floatEquals(60, inner.max);
	}

	public function testClampPan_ShiftsBackInside() {
		// A pan that would push the window fully left of the original domain
		// shifts back instead of inverting the domain.
		final domain = ZoomTools.clampPan(-5, -2, 0, 100);
		Assert.floatEquals(0, domain.min);
		Assert.floatEquals(3, domain.max);
	}

	public function testClampPan_PartiallyOutside() {
		// Window straddling the right edge: clamped flush to it.
		final domain = ZoomTools.clampPan(80, 120, 0, 100);
		Assert.floatEquals(60, domain.min);
		Assert.floatEquals(100, domain.max);
	}

	public function testClampPan_InsideUnchanged() {
		final domain = ZoomTools.clampPan(20, 60, 0, 100);
		Assert.floatEquals(20, domain.min);
		Assert.floatEquals(60, domain.max);
	}
}