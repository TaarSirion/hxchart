import hxchart.tests.TestDateTools;
import hxchart.tests.TestDateTickInfo;
import hxchart.tests.TestBar;
import hxchart.tests.TestUtils;
import hxchart.tests.TestArrayTools;
import hxchart.tests.TestStringTickInfo;
import hxchart.tests.TestNumericTickInfo;
import hxchart.tests.TestLegendInfo;
import hxchart.tests.TestLegend;
import hxchart.tests.TestAxisInfo;
import hxchart.tests.TestAxis;
import hxchart.tests.TestValueAxis;
import hxchart.tests.TestVoteBar;
import hxchart.tests.TestScatter;
import hxchart.tests.TestPie;
import hxchart.tests.TestSpecTools;
import hxchart.tests.TestSpecDiff;
import hxchart.tests.TestInvalidation;
import hxchart.tests.TestHitTester;
import hxchart.tests.TestEventBus;
import hxchart.tests.TestZoomTools;
import hxchart.tests.TestTrigonometry;
import hxchart.tests.TestTrailCalcs;
import utest.ui.Report;
import utest.Runner;

class TestAll {
	public static function main() {
		var runner = new Runner();
		runner.addCase(new TestScatter());
		runner.addCase(new TestPie());
		runner.addCase(new TestSpecTools());
		runner.addCase(new TestSpecDiff());
		runner.addCase(new TestInvalidation());
		runner.addCase(new TestHitTester());
		runner.addCase(new TestEventBus());
		runner.addCase(new TestZoomTools());
		runner.addCase(new TestAxisInfo());
		runner.addCase(new TestAxis());
		runner.addCase(new TestValueAxis());
		runner.addCase(new TestVoteBar());
		runner.addCase(new TestLegend());
		runner.addCase(new TestLegendInfo());
		runner.addCase(new TestNumericTickInfo());
		runner.addCase(new TestStringTickInfo());
		runner.addCase(new TestArrayTools());
		runner.addCase(new TestTrigonometry());
		runner.addCase(new TestUtils());
		runner.addCase(new TestBar());
		runner.addCase(new TestTrailCalcs());
		runner.addCase(new TestDateTools());
		runner.addCase(new TestDateTickInfo());
		Report.create(runner);
		runner.run();
		// });
	}
}
