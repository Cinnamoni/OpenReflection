// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.File;
import java.io.PrintStream;
import java.lang.reflect.InvocationTargetException;
import java.net.URL;
import java.net.URLClassLoader;
import java.nio.file.Path;
import java.util.Locale;
import java.util.Properties;
import java.util.TimeZone;

/** Shares only the JVM startup. Each reviewed check gets a fresh app class loader. */
final class JavaCheckBatch {
    private JavaCheckBatch() {}

    static void invoke(String name) throws Throwable {
        String[] entries=System.getProperty("java.class.path").split(
            java.util.regex.Pattern.quote(File.pathSeparator));
        URL[] urls=new URL[entries.length];
        for(int i=0;i<entries.length;i++)urls[i]=Path.of(entries[i]).toUri().toURL();
        Thread thread=Thread.currentThread();
        ClassLoader parent=thread.getContextClassLoader();
        Locale locale=Locale.getDefault(),display=Locale.getDefault(Locale.Category.DISPLAY),
            format=Locale.getDefault(Locale.Category.FORMAT);
        TimeZone zone=TimeZone.getDefault();
        Properties properties=(Properties)System.getProperties().clone();
        PrintStream stdout=System.out,stderr=System.err;
        try(URLClassLoader loader=new URLClassLoader(urls,ClassLoader.getPlatformClassLoader())){
            loader.setDefaultAssertionStatus(true);
            thread.setContextClassLoader(loader);
            try{
                Class<?> type=Class.forName(name,true,loader);
                if(!type.desiredAssertionStatus()||type.getClassLoader()!=loader)
                    throw new IllegalStateException("Assertions or class isolation unavailable");
                var main=type.getDeclaredMethod("main",String[].class);
                main.setAccessible(true);
                try{main.invoke(null,(Object)new String[0]);}
                catch(InvocationTargetException failure){throw failure.getCause();}
                for(Thread other:Thread.getAllStackTraces().keySet())
                    if(other!=thread&&other.isAlive()&&other.getContextClassLoader()==loader)
                        throw new IllegalStateException("Check leaked a thread: "+other.getName());
                if(!properties.equals(System.getProperties())||!locale.equals(Locale.getDefault())
                    ||!display.equals(Locale.getDefault(Locale.Category.DISPLAY))
                    ||!format.equals(Locale.getDefault(Locale.Category.FORMAT))
                    ||!zone.equals(TimeZone.getDefault())||stdout!=System.out||stderr!=System.err)
                    throw new IllegalStateException("Check changed shared JVM state");
            }finally{
                thread.setContextClassLoader(parent);
                if(!properties.equals(System.getProperties()))System.setProperties(properties);
                if(!locale.equals(Locale.getDefault()))Locale.setDefault(locale);
                if(!display.equals(Locale.getDefault(Locale.Category.DISPLAY)))Locale.setDefault(Locale.Category.DISPLAY,display);
                if(!format.equals(Locale.getDefault(Locale.Category.FORMAT)))Locale.setDefault(Locale.Category.FORMAT,format);
                if(!zone.equals(TimeZone.getDefault()))TimeZone.setDefault(zone);
                if(stdout!=System.out)System.setOut(stdout);
                if(stderr!=System.err)System.setErr(stderr);
            }
        }
    }

    public static void main(String[] args) {
        if(!JavaCheckBatch.class.desiredAssertionStatus()||args.length==0)
            throw new IllegalStateException("Batch needs assertions and checks");
        boolean failed=false;
        for(String name:args){
            long start=System.nanoTime();
            int status=0;
            try{invoke(name);}
            catch(Throwable error){error.printStackTrace();status=1;failed=true;}
            System.out.printf(java.util.Locale.ROOT,"[java-ci-batch] %s %.6f %d%n",
                name,(System.nanoTime()-start)/1e9,status);
        }
        if(failed)System.exit(1);
    }
}
