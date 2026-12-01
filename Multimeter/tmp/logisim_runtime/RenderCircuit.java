import java.awt.Canvas;
import java.awt.Color;
import java.awt.Font;
import java.awt.RenderingHints;
import java.awt.image.BufferedImage;
import java.io.File;
import java.util.List;
import javax.imageio.ImageIO;
import com.cburch.logisim.Main;
import com.cburch.logisim.circuit.CircuitState;
import com.cburch.logisim.comp.ComponentDrawContext;
import com.cburch.logisim.file.Loader;
import com.cburch.logisim.proj.Project;

/** Renders a circuit on a white background for checking placement and wiring. */
public class RenderCircuit {
    public static void main(String[] args) throws Exception {
        Main.headless = true;
        var file = new Loader(null).openLogisimFile(new File(args[0]));
        var project = new Project(file);
        var circuit = file.getCircuit(args[1]);
        var state = CircuitState.createRootState(project, circuit, Thread.currentThread());
        state.getPropagator().propagate();

        var bounds = circuit.getBounds();
        var image = new BufferedImage(bounds.getWidth() + 64, bounds.getHeight() + 64, BufferedImage.TYPE_INT_RGB);
        var graphics = image.createGraphics();
        graphics.setColor(Color.WHITE);
        graphics.fillRect(0, 0, image.getWidth(), image.getHeight());
        graphics.setColor(Color.BLACK);
        graphics.setFont(new Font(Font.SANS_SERIF, Font.PLAIN, 12));
        graphics.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
        graphics.translate(32 - bounds.getX(), 32 - bounds.getY());
        graphics.setClip(bounds.getX() - 32, bounds.getY() - 32, image.getWidth(), image.getHeight());
        var context = new ComponentDrawContext(new Canvas(), circuit, state, graphics, graphics);
        context.setShowState(true);
        context.setShowColor(true);
        circuit.draw(context, List.of());
        graphics.dispose();
        ImageIO.write(image, "png", new File(args[2]));
        System.exit(0);
    }
}
