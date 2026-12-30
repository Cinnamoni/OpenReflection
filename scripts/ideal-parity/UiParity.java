// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.awt.image.BufferedImage;
import java.io.File;
import java.io.FileOutputStream;
import javax.imageio.ImageIO;

/** Generate synthetic proofs and complete offline image messages. Never opens a radio. */
public final class UiParity {
    public static void main(String[] args) throws Exception {
        final int width = 1200, height = 1600;
        for (int id : new int[]{Skipper.ID, Skipper.IDEAL, Skipper.REFINED}) {
            int[] pixels = new int[width * height];
            for (int i = 0; i < pixels.length; i++) {
                int x = i % width, y = i / width;
                pixels[i] = 0xff000000 | ((255 * x / (width - 1)) << 16)
                    | ((255 * y / (height - 1)) << 8) | (((x / 17) ^ (y / 13)) * 7 & 255);
            }
            Panel[] tables = new Panel[64];
            int slot = SpectraLooks.slot(id);
            tables[slot] = id == Skipper.ID ? Skipper.table()
                : id == Skipper.IDEAL ? Skipper.ideal() : Skipper.refined();
            Look look = new Look();
            look.auto = false;
            look.profile = Profile.ANIME;
            look.mode = SkipperHybrid.BALANCED;
            look.selectTable(slot);
            look.configureNeonScene(pixels, 0, 0, width, height, tables);
            byte[] raw = look.renderColor(pixels, tables, Studio.PAPER);
            if (raw.length != width * height / 2) throw new AssertionError("Unexpected raster length");
            String path = new File(args[0], Integer.toString(id)).getPath();
            try (FileOutputStream out = new FileOutputStream(path + ".ink")) {
                out.write(raw);
            }
            try (FileOutputStream out = new FileOutputStream(path + ".wire")) {
                // The final message at count(raw) terminates the image update.
                for (int part = 0; part <= Photo.count(raw); part++) out.write(Photo.message(raw, part));
            }
            BufferedImage image = new BufferedImage(width, height, BufferedImage.TYPE_INT_RGB);
            image.setRGB(0, 0, width, height, Studio.unpack(raw, Photo.palette), 0, width);
            if (!ImageIO.write(image, "PNG", new File(path + ".png"))) throw new AssertionError("No PNG writer");
        }
    }
}
