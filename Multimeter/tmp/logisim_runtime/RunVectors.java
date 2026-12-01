import java.io.File;
import com.cburch.logisim.Main;
import com.cburch.logisim.circuit.CircuitState;
import com.cburch.logisim.circuit.TestVectorEvaluator;
import com.cburch.logisim.data.TestVector;
import com.cburch.logisim.file.Loader;
import com.cburch.logisim.proj.Project;

/** Evaluates native vector files with the Logisim simulation engine. */
public class RunVectors {
    public static void main(String[] args) throws Exception {
        if (args.length < 3 || args.length % 2 != 1) {
            throw new IllegalArgumentException("usage: RunVectors PROJECT CIRCUIT VECTOR [CIRCUIT VECTOR ...]");
        }
        Main.headless = true;
        var file = new Loader(null).openLogisimFile(new File(args[0]));
        var project = new Project(file);
        int failures = 0;
        for (int i = 1; i < args.length; i += 2) {
            var circuit = file.getCircuit(args[i]);
            if (circuit == null) throw new IllegalArgumentException("Unknown circuit: " + args[i]);
            var state = CircuitState.createRootState(project, circuit, Thread.currentThread());
            var vector = new TestVector(new File(args[i + 1]));
            var evaluator = new TestVectorEvaluator(state, vector);
            var result = evaluator.evaluate((index, reports) -> {
                if (!reports.isEmpty()) {
                    System.out.println("  vector " + (index + 1) + ": " + reports);
                }
            });
            System.out.printf("%s: %d passed, %d failed%n", circuit.getName(), result[0], result[1]);
            failures += result[1];
        }
        System.exit(failures == 0 ? 0 : 1);
    }
}
