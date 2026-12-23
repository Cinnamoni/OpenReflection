// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

final class JavaBatchIsolationCheck {
    public static final class Counter {
        static int count;
        public static void main(String[] args){
            assert ++count==1:"each check must start with fresh static state";
        }
    }
    public static final class Failure {
        public static void main(String[] args){assert false:"intentional assertion";}
    }
    public static void main(String[] args)throws Throwable{
        JavaCheckBatch.invoke(Counter.class.getName());
        JavaCheckBatch.invoke(Counter.class.getName());
        boolean failed=false;
        try{JavaCheckBatch.invoke(Failure.class.getName());}
        catch(AssertionError error){failed=true;}
        assert failed:"batch must propagate assertion failures";
        System.out.println("Batch classloader and assertion isolation passed");
    }
}
