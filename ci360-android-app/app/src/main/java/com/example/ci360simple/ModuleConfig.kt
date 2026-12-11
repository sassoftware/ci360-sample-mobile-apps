package com.example.ci360simple

import android.content.Context
import org.json.JSONObject
import java.io.File

/**
 * Which Home-screen modules are enabled -- read from a JSON file an external tool pushes
 * into this app's own external files dir (no permission needed). Missing or unreadable file
 * means "everything enabled" -- the current default state, so nothing regresses if the file
 * was never pushed.
 */
object ModuleConfig {
    // "productViewCartEvent" is not its own toggle -- it's grouped under "events" now,
    // alongside Custom Event and newPage Event (all three reached from the Events hub screen).
    // "home"/"info"/"settings" are the bottom-nav tabs themselves -- each one is independently
    // toggleable too, so the nav bar can build up tab-by-tab instead of appearing all at once.
    val ALL = listOf(
        "home", "info", "settings",
        "initialize", "resetDeviceId", "disableSdk", "events", "debugLog",
        "profile", "notifications", "content", "search", "diagnostics", "location",
        "detachIdentity", "detachReinitialize", "newSession", "spotDefinitions",
        "serverEvents", "serverContent",
    )

    fun enabled(context: Context): Set<String> {
        val file = File(context.getExternalFilesDir(null), "modules.json")
        if (!file.isFile) return ALL.toSet()
        return try {
            val json = JSONObject(file.readText())
            val array = json.optJSONArray("enabled") ?: return ALL.toSet()
            (0 until array.length()).map { array.getString(it) }.toSet()
        } catch (error: Exception) {
            ALL.toSet()
        }
    }
}
