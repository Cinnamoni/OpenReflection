// SPDX-License-Identifier: GPL-3.0-only
import java.awt.*;
import java.awt.geom.*;
import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.nio.*;
import java.nio.file.*;
import javax.imageio.ImageIO;
import javax.xml.parsers.DocumentBuilderFactory;
import org.w3c.dom.*;

class WindowsIcon {
    static final int[] SIZES = {16, 20, 24, 32, 40, 48, 64, 96, 128, 256};

    static Element read(Path file) throws Exception {
        var factory = DocumentBuilderFactory.newInstance();
        factory.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true);
        return factory.newDocumentBuilder().parse(file.toFile()).getDocumentElement();
    }

    static double number(Element e, String name) {
        return Double.parseDouble(e.getAttribute("android:" + name));
    }

    // The Android foreground uses absolute, closed polygons. Reject new
    // commands explicitly so a changed asset cannot silently lose detail.
    static Path2D polygon(String data) {
        if (!data.matches("M[^A-Za-z]+(L[^A-Za-z]+)+Z"))
            throw new IllegalArgumentException("Unsupported launcher path: " + data);
        var path = new Path2D.Double();
        for (String pair : data.substring(1, data.length()-1).split("L")) {
            String[] xy = pair.trim().split("[,\\s]+");
            if (xy.length != 2) throw new IllegalArgumentException(data);
            double x = Double.parseDouble(xy[0]), y = Double.parseDouble(xy[1]);
            if (path.getCurrentPoint() == null) path.moveTo(x,y);
            else path.lineTo(x,y);
        }
        path.closePath();
        return path;
    }

    static byte[] render(Element vector, Color background, int size) throws Exception {
        var image = new BufferedImage(size,size,BufferedImage.TYPE_INT_ARGB);
        var g = image.createGraphics();
        g.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
        g.setColor(background);
        g.fill(new RoundRectangle2D.Double(0,0,size,size,size*.4,size*.4));
        // Android adaptive icons show the central 72 dp of a 108 dp layer.
        g.translate(size*.5,size*.5);
        g.scale(size*1.5/number(vector,"viewportWidth"),size*1.5/number(vector,"viewportHeight"));
        Element group = (Element)vector.getElementsByTagName("group").item(0);
        g.translate(number(group,"translateX")-number(vector,"viewportWidth")/2,
                    number(group,"translateY")-number(vector,"viewportHeight")/2);
        var paths = group.getElementsByTagName("path");
        if (paths.getLength()==0 || paths.getLength()!=vector.getElementsByTagName("path").getLength())
            throw new IllegalArgumentException("Expected one launcher artwork group");
        for (int i=0; i<paths.getLength(); i++) {
            Element p = (Element)paths.item(i);
            g.setColor(Color.decode(p.getAttribute("android:fillColor")));
            g.setComposite(AlphaComposite.SrcOver.derive((float)number(p,"fillAlpha")));
            g.fill(polygon(p.getAttribute("android:pathData")));
        }
        g.dispose();
        var png = new ByteArrayOutputStream();
        ImageIO.write(image,"png",png);
        return png.toByteArray();
    }

    public static void main(String[] args) throws Exception {
        Path res = Path.of(args[0]);
        Element vector = read(res.resolve("drawable/art.xml"));
        var colors = read(res.resolve("values/colors.xml")).getElementsByTagName("color");
        Color background = null;
        for (int i=0; i<colors.getLength(); i++) {
            Element color = (Element)colors.item(i);
            if ("icon_bg".equals(color.getAttribute("name")))
                background = Color.decode(color.getTextContent().trim());
        }
        if (background==null) throw new IllegalArgumentException("Missing icon_bg");
        var directory = ByteBuffer.allocate(6+16*SIZES.length).order(ByteOrder.LITTLE_ENDIAN);
        directory.putShort((short)0).putShort((short)1).putShort((short)SIZES.length);
        var images = new ByteArrayOutputStream();
        for (int size : SIZES) {
            byte[] png = render(vector,background,size);
            directory.put((byte)size).put((byte)size).putShort((short)0)
                .putShort((short)1).putShort((short)32).putInt(png.length)
                .putInt(directory.capacity()+images.size());
            images.write(png);
        }
        try (var out = Files.newOutputStream(Path.of(args[1]))) {
            out.write(directory.array());
            images.writeTo(out);
        }
    }
}
