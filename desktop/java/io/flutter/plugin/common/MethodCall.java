// SPDX-License-Identifier: GPL-3.0-only
package io.flutter.plugin.common;
import java.util.Map;
import java.util.List;
public final class MethodCall {
    public final String method;
    public final Object arguments;
    public final List<String> paths;
    public MethodCall(String method,Object arguments){this(method,arguments,List.of());}
    public MethodCall(String method,Object arguments,List<String> paths){
        this.method=method;this.arguments=arguments;this.paths=List.copyOf(paths);
    }
    @SuppressWarnings("unchecked") public <T>T argument(String key){return arguments instanceof Map?(T)((Map<?,?>)arguments).get(key):null;}
    @SuppressWarnings("unchecked") public <T>T arguments(){return (T)arguments;}
    public boolean hasArgument(String key){return arguments instanceof Map&&((Map<?,?>)arguments).containsKey(key);}
}
