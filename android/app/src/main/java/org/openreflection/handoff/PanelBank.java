// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Immutable bank snapshot. Lazy additions share the existing calibration identity. */
final class PanelBank {
    final Panel[] panels;
    final Object generation;
    final String derivativeBase;
    final Panel derivativeParent;

    PanelBank(Panel[] panels){this(panels,null,null);}
    PanelBank(Panel[] panels,String baseName,Panel parent){this(panels,new Object(),baseName,parent);}
    private PanelBank(Panel[] panels,Object generation,String baseName,Panel parent){
        this.panels=panels;
        this.generation=generation;
        derivativeBase=baseName;
        derivativeParent=parent;
    }

    String derivativeIdentity(){return derivativeParent.contentIdentity()+"/"+DerivedTableBank.PATCH_REVISION;}

    PanelBank withLazyTables(Panel[] next){
        if(next==panels)return this;
        // Keep the identity only for additional tables. Replacements or removals
        // must invalidate previously rendered pigments.
        if(next.length!=panels.length)return new PanelBank(next,derivativeBase,derivativeParent);
        for(int i=0;i<panels.length;i++)
            if(panels[i]!=null&&panels[i]!=next[i])return new PanelBank(next,derivativeBase,derivativeParent);
        return new PanelBank(next,generation,derivativeBase,derivativeParent);
    }
}
