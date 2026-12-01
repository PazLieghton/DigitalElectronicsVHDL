import java.io.File;
import com.cburch.logisim.Main;
import com.cburch.logisim.file.Loader;
class ShowCircuits {
  public static void main(String[] args) throws Exception {
    Main.headless = true;
    var f = new Loader(null).openLogisimFile(new File(args[0]));
    for (var c : f.getCircuits()) System.out.println("CIRCUIT <"+c.getName()+">");
    System.exit(0);
  }
}
