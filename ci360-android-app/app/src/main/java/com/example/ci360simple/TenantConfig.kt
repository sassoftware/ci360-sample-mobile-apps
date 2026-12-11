package com.example.ci360simple

import android.content.Context

/** One record only -- deliberately no preset list, no active/inactive concept. */
data class TenantConfig(val tenantId: String, val appId: String, val tagServer: String)

class TenantConfigStore(context: Context) {
    private val preferences = context.getSharedPreferences("ci360_tenant_config", Context.MODE_PRIVATE)

    fun current(): TenantConfig? {
        val tenantId = preferences.getString("tenantId", "") ?: ""
        val appId = preferences.getString("appId", "") ?: ""
        val tagServer = preferences.getString("tagServer", "") ?: ""
        if (tenantId.isBlank() && appId.isBlank() && tagServer.isBlank()) return null
        return TenantConfig(tenantId, appId, tagServer)
    }

    fun save(config: TenantConfig) {
        preferences.edit()
            .putString("tenantId", config.tenantId)
            .putString("appId", config.appId)
            .putString("tagServer", config.tagServer)
            .apply()
    }

    fun clear() {
        preferences.edit().clear().apply()
    }
}
