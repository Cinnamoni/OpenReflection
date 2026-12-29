// SPDX-License-Identifier: GPL-3.0-only
package android.graphics;
import java.awt.*;
import java.awt.geom.*;
import java.util.ArrayDeque;
public final class Canvas {
    private Graphics2D graphics;
    private final int width,height;
    private final ArrayDeque<Graphics2D> stack=new ArrayDeque<>();
    public Canvas(Bitmap b){graphics=b.image.createGraphics();width=b.getWidth();height=b.getHeight();b.attach(this);}
    public void drawColor(int color){var old=graphics.getTransform();graphics.setTransform(new AffineTransform());graphics.setColor(new java.awt.Color(color,true));graphics.fillRect(0,0,width,height);graphics.setTransform(old);}
    void release(){graphics.dispose();while(!stack.isEmpty())stack.pop().dispose();}
    public void save(){stack.push(graphics);graphics=(Graphics2D)graphics.create();}
    public void restore(){graphics.dispose();graphics=stack.pop();}
    public void translate(float x,float y){graphics.translate(x,y);}
    public void scale(float x,float y){graphics.scale(x,y);}
    public void rotate(float d){graphics.rotate(Math.toRadians(d));}
    public void clipRect(float l,float t,float r,float b){graphics.clip(new Rectangle2D.Float(l,t,r-l,b-t));}
    public void drawBitmap(Bitmap b,Object ignored,RectF r,Paint p){
        graphics.setRenderingHint(RenderingHints.KEY_INTERPOLATION,RenderingHints.VALUE_INTERPOLATION_BILINEAR);
        var transform=new AffineTransform();transform.translate(r.left,r.top);transform.scale((r.right-r.left)/b.getWidth(),(r.bottom-r.top)/b.getHeight());
        graphics.drawImage(b.image,transform,null);
    }
}
