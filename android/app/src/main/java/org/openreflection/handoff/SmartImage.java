package org.openreflection.handoff;

import java.util.*;

/** Bounded CPU analysis of the framed source before adjustments and quantisation. */
final class SmartImage {
    private static int limit(double value,int lo,int hi){
        return Math.max(lo,Math.min(hi,(int)Math.round(value)));
    }
    private static int percentile(int[] bins,int count,double p){
        int total=0;
        for(int i=0;i<256;i++)if((total+=bins[i])>=count*p)return i;
        return 255;
    }
    static List<Map<String,Object>> suggest(int[] pixels,int left,int top,int right,int bottom,boolean advanced){
        left=Math.max(0,left);right=Math.min(1200,right);
        top=Math.max(0,top);bottom=Math.min(1600,bottom);
        if(right<=left||bottom<=top)throw new IllegalArgumentException("Move the photo inside the frame first.");
        int[] histogram=new int[256];
        int count=0;
        double gray=0,purple=0,skin=0,portraitArea=0,green=0,blue=0,warm=0,flat=0,edges=0,gradient=0;
        double dark=0,white=0,gamut=0,chroma=0;
        int step=Math.max(1,(int)Math.sqrt((right-left)*(bottom-top)/60000.));
        // Sample within each cell to avoid locking to repeating text or screentones.
        Random jitter=new Random(621);
        for(int row=top;row<bottom;row+=step)for(int col=left;col<right;col+=step){
            int y=row+jitter.nextInt(Math.min(step,bottom-row));
            int x=col+jitter.nextInt(Math.min(step,right-col));
            int i=y*1200+x,c=pixels[i],r=c>>16&255,g=c>>8&255,b=c&255;
            int l=Quality.luma(c),spread=Cartoon.spread(r,g,b);
            histogram[l]++;count++;
            if(SpectraLooks.skinMask(r,g,b)>.35)portraitArea++;
            chroma+=spread;
            if(l<55)dark++;
            if(l>225)white++;
            if(spread<16)gray++;
            else {
                if(Math.abs(r-g)+b>255)gamut++;
                if(r>g+15&&b>g+18&&r*2>b)purple++;
                if(r>95&&r>g+9&&g>b+3&&g-b<55&&r-g<76&&b>45)skin++;
                if(b>r+20&&b>=g-42&&g>=r-12)blue++;
                else if(g>r+12&&g>b+6)green++;
                if(r>b+95&&r>g+20)warm++;
            }
            int dx=Math.abs(l-Quality.luma(pixels[x+2<right?i+2:i]));
            int dy=Math.abs(l-Quality.luma(pixels[y+2<bottom?i+2400:i]));
            int delta=Math.max(dx,dy);
            if(delta<=2)flat++;
            else if(delta<=12)gradient++;
            else if(delta>47)edges++;
        }
        double n=count;
        gray/=n;purple/=n;skin/=n;green/=n;blue/=n;warm/=n;flat/=n;
        edges/=n;gradient/=n;dark/=n;white/=n;gamut/=n;chroma/=n;
        int lo=percentile(histogram,count,.05),mid=percentile(histogram,count,.5),hi=percentile(histogram,count,.95);
        boolean mono=gray>.992,lines=flat>.48&&edges>.035;
        boolean illustration=!mono&&chroma>18&&flat>.44&&edges>.012;
        boolean shaded=gradient>.16||(!lines&&flat>.60&&hi-lo>55);
        Profile profile=Profile.STANDARD;
        String color="Standard",reason="Balanced tones";
        if(white>.59&&edges>.018&&gray>.78){
            profile=Profile.DOCUMENT;reason="High contrast on light paper";
        }else if(mono&&lines){
            profile=Profile.MANGA;reason="Monochrome line work";
        }else if(purple>.085){
            profile=Profile.ORCHID;color="Cel Colour";reason="Violet and magenta";
        }else if(lines&&chroma>23){
            profile=Profile.ANIME;color="Cel Colour";reason="Flat fills and strong contours";
        }else if(skin>.18&&warm<.55){
            profile=Profile.PEOPLE;color="Portrait Soft";reason="Warm skin-like tones";
        }else if(dark>.45&&chroma>38){
            profile=Profile.NEON;color="Night Glow";reason="Colour in deep shadows";
        }else if(blue>.25&&blue>green){
            profile=Profile.SEA;color="Landscape";reason="Blue skies and turquoise water";
        }else if(!lines&&gradient>.18&&chroma>35&&flat<.32&&edges>.045){
            profile=Profile.PAINTING;color="Pastel Wash";reason="Textured colour transitions";
        }else if(warm>.30){
            profile=Profile.SUNSET;color="Landscape";reason="Warm reds and golds";
        }else if(green>.12||blue>.25){
            profile=green>.12?Profile.NATURE:Profile.SEA;color="Landscape";reason="Greens and blues";
        }else if(dark>.38){
            color="Night Glow";reason="Deep shadows";
        }else if(white>.32&&chroma>14){
            profile=Profile.WASH;color="Pastel Wash";reason="Light pastel tones";
        }else if(chroma>30&&gamut<.08)color="Landscape";
        boolean text=profile==Profile.DOCUMENT||profile==Profile.MANGA;
        boolean soft=profile==Profile.PEOPLE||profile==Profile.WASH;
        List<Map<String,Object>> results=new ArrayList<>();
        for(int k=0;k<3;k++){
            Map<String,Object> m=new LinkedHashMap<>();
            m.put("title",k==0?reason:k==1?"Softer tones":"Crisper detail");
            // Specialised scene detection still tunes colour and detail, but
            // every new draft can be recreated with the public profiles.
            String name="Default";
            switch(profile){
                case PEOPLE:name=Profile.PEOPLE.title;break;
                case SEA:name=(k==1?Profile.NATURE:Profile.SEA).title;break;
                case SUNSET:case NATURE:name=Profile.NATURE.title;break;
                case DOCUMENT:case MANGA:if(mono)name=Profile.MANGA.title;break;
                case ANIME:name=(k==1?Profile.CEL_SHADE:Profile.ANIME).title;break;
                default:if(illustration)name=Profile.CEL_SHADE.title;
            }
            m.put("profile",name);
            m.put("text",text);
            m.put("color",k==0?color:k==1?"Pastel Wash":mono?"Standard":"Cel Colour");
            m.put("gradient",!text&&shaded);
            m.put("illustration",illustration);
            m.put("violet",purple>.055);
            m.put("mono",mono);
            m.put("skinNatural",!mono&&portraitArea/n>.15);
            m.put("mixed",!mono&&(gamut>.09||dark>.16&&white>.10||skin>.08&&green+blue>.12));
            m.put("Adaptive sharpening",text?0:limit((soft?12:illustration?22:29)+
                (k==1?-10:k==2?12:0)-edges*42,0,46));
            m.put("Smoothing",illustration?k==1?78:60:soft?40:25);
            m.put("Brightness",text?0:limit((124-mid)*.105+(k==1?4:0),-7,14));
            m.put("Contrast",limit(100+(195-hi+lo)*.075+(k==2?7:k==1?-5:0),94,119));
            m.put("Saturation",mono?100:limit(108-.11*chroma-18*gamut+(k==1?-5:k==2?4:0),90,114));
            m.put("Sharpness",limit((text?32:soft?9:18)-edges*55+(k==2?10:k==1?-6:0),5,54));
            m.put("Clarity",limit((soft?5:13)+10*gradient+(k==2?10:k==1?-6:0),0,32));
            m.put("Edges",limit(profile.edges+(k==2?8:0),35,100));
            m.put("Strength",text||lines?100:k==1?92:100);
            m.put("Shadows",text?0:limit(dark*18,0,11));
            m.put("Highlights",text?0:limit(white*14,0,9));
            m.put("Purple",purple>.085?limit(8-12*gamut,0,8):0);
            if(advanced)m.put("Text protection",text?1:0);
            results.add(m);
        }
        return results;
    }
}
