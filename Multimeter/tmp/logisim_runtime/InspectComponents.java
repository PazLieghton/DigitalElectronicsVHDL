import java.io.File;
import com.cburch.logisim.Main;
import com.cburch.logisim.file.Loader;
import com.cburch.logisim.proj.Project;

public class InspectComponents {
    public static void main(String[] args) throws Exception {
        Main.headless = true;
        var file = new Loader(null).openLogisimFile(new File(args[0]));
        var project = new Project(file);
        var circuit = file.getCircuit(args[1]);
        for (var c : circuit.getNonWires()) {
            if (!c.getFactory().getName().contains(args[2])) continue;
            System.out.println(c.getFactory().getName() + " " + c.getLocation() + " bounds " + c.getBounds());
            for (var end : c.getEnds()) {
                System.out.println("  " + end.getLocation() + " input=" + end.isInput());
            }
        }
        System.exit(0);
    }
}
