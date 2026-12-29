// SPDX-License-Identifier: GPL-3.0-only
package android.util;
public final class Log {
    public static int w(String tag,String msg){System.err.println(tag+": "+msg);return 0;}
    public static int w(String tag,String msg,Throwable error){System.err.println(tag+": "+msg+": "+error);return 0;}
}
