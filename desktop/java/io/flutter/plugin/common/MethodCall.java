// SPDX-License-Identifier: GPL-3.0-only
package io.flutter.plugin.common;
import java.util.Map;
public final class MethodCall {
    public final String method;
    public final Object arguments;
    public MethodCall(String method,Object arguments){this.method=method;this.arguments=arguments;}
    @SuppressWarnings("unchecked") public <T>T argument(String key){return arguments instanceof Map?(T)((Map<?,?>)arguments).get(key):null;}
    @SuppressWarnings("unchecked") public <T>T arguments(){return (T)arguments;}
    public boolean hasArgument(String key){return arguments instanceof Map&&((Map<?,?>)arguments).containsKey(key);}
}
