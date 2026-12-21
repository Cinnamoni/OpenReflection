// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Immutable bank snapshot. Lazy additions share the existing calibration identity. */
final class PanelBank {
    final Panel[] panels;
    final Object generation;

    PanelBank(Panel[] panels){this(panels,new Object());}
    private PanelBank(Panel[] panels,Object generation){
        this.panels=panels;
        this.generation=generation;
    }

    PanelBank withLazyTables(Panel[] next){
        if(next==panels)return this;
        // Keep the identity only for additional tables. Replacements or removals
        // must invalidate previously rendered pigments.
        if(next.length!=panels.length)return new PanelBank(next);
        for(int i=0;i<panels.length;i++)
            if(panels[i]!=null&&panels[i]!=next[i])return new PanelBank(next);
        return new PanelBank(next,generation);
    }
}
