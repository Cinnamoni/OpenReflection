// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.io.*;
import java.util.zip.GZIPInputStream;
/** Independent Ideal palette-mixture grid, generated from the
 * app's own paper palette and its independent spectral anchors. */
final class IdealYellowGrid {
    final float[][] weights=new float[32768][5],model=new float[32768][7];
    private static final class Holder {static final IdealYellowGrid GRID=load();}
    static IdealYellowGrid data(){return Holder.GRID;}
    private static IdealYellowGrid load(){
        try(InputStream resource=IdealYellowGrid.class.getResourceAsStream("ideal-yellow-grid.bin.gz")){
            if(resource==null)return null;
            try(DataInputStream in=new DataInputStream(new BufferedInputStream(new GZIPInputStream(resource)))){
                if(in.readInt()!=0x49594731||in.readInt()!=32)return null;
                IdealYellowGrid grid=new IdealYellowGrid();
                for(float[][] array:new float[][][]{grid.weights,grid.model})for(float[] row:array)for(int i=0;i<row.length;i++){
                    float value=in.readFloat();if(!Float.isFinite(value)||value<0||value>1.0001f)return null;row[i]=value;
                }
                return in.read()==-1?grid:null;
            }
        }catch(IOException ex){return null;}
    }
}
