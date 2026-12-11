package com.example.ci360simple

import android.content.Context

/** Spot IDs the Content, Search, and Server-Side Content screens read from -- editable on the
 * Spot Definitions screen. Mirrors the reference app's SpotSettingsStore/SpotSettings. */
data class SpotSettings(
    val contentInline: String = "InlineSpot",
    val contentInterstitial: String = "InterstitialSpot",
    val contentDataOnly: String = "DataOnlySpot",
    val searchJson: String = "JsonSpot",
    val searchHtml: String = "HtmlSpot",
    val serverSideContent: String = "ServerSideSpot",
)

class SpotSettingsStore(context: Context) {
    private val preferences = context.getSharedPreferences("ci360_spot_settings", Context.MODE_PRIVATE)

    fun load(): SpotSettings {
        val defaults = SpotSettings()
        return SpotSettings(
            contentInline = value("contentInline", defaults.contentInline),
            contentInterstitial = value("contentInterstitial", defaults.contentInterstitial),
            contentDataOnly = value("contentDataOnly", defaults.contentDataOnly),
            searchJson = value("searchJson", defaults.searchJson),
            searchHtml = value("searchHtml", defaults.searchHtml),
            serverSideContent = value("serverSideContent", defaults.serverSideContent),
        )
    }

    fun save(settings: SpotSettings) {
        preferences.edit()
            .putString("contentInline", settings.contentInline.trim())
            .putString("contentInterstitial", settings.contentInterstitial.trim())
            .putString("contentDataOnly", settings.contentDataOnly.trim())
            .putString("searchJson", settings.searchJson.trim())
            .putString("searchHtml", settings.searchHtml.trim())
            .putString("serverSideContent", settings.serverSideContent.trim())
            .apply()
    }

    fun reset() {
        preferences.edit().clear().apply()
    }

    private fun value(key: String, fallback: String) = preferences.getString(key, fallback)?.trim().orEmpty().ifBlank { fallback }
}
