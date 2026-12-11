package com.ci360.mobile.core;

import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.Map;

/** Builds the tenant-free canonical Diagnostics result from SDK and runtime-host values. */
public final class CI360DiagnosticsValues {
    private CI360DiagnosticsValues() {}

    public static Map<String, Object> merge(
        Map<String, Object> sdkValues,
        Map<String, Object> activeConfiguration
    ) {
        Map<String, Object> sdk = sdkValues == null
            ? Collections.<String, Object>emptyMap()
            : sdkValues;
        Map<String, Object> configuration = activeConfiguration == null
            ? Collections.<String, Object>emptyMap()
            : activeConfiguration;
        Map<String, Object> result = new LinkedHashMap<>(sdk);
        result.put(
            "gatewayHost",
            gatewayHost(firstNonBlank(
                configuration.get("gatewayHost"),
                configuration.get("tagServer"),
                sdk.get("tagServer")
            ))
        );
        result.put(
            "externalTenant",
            firstNonBlank(
                configuration.get("externalTenant"),
                configuration.get("externalTenantId"),
                configuration.get("tenantId"),
                sdk.get("tenantId")
            )
        );
        result.put("appId", firstNonBlank(configuration.get("appId")));
        return result;
    }

    static String gatewayHost(String value) {
        String normalized = value.trim().replaceAll("/+$", "");
        return normalized.replaceFirst("(?i)/t/mobile$", "").replaceAll("/+$", "");
    }

    private static String firstNonBlank(Object... values) {
        for (Object value : values) {
            if (value == null) continue;
            String text = String.valueOf(value).trim();
            if (!text.isEmpty()) return text;
        }
        return "";
    }
}
