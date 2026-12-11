package com.example.ci360simple

/**
 * The exact codepoints the reference app uses for these icons in its own Material Icons font
 * (shared/design/icons.json's "kotlinCodepoint" values), so this app's icons are pixel-identical
 * to the original, not hand-drawn approximations.
 */
object Ci360Icons {
    private val CODEPOINTS = mapOf(
        "home" to 61703,
        "info" to 58173,
        "settings" to 62318,
        "config" to 983640,
        "initialize" to 61503,
        "disable" to 61058,
        "resetDeviceId" to 62086,
        "events" to 58783,
        "debug" to 63581,
        "profile" to 58519,
        "notifications" to 57685,
        "content" to 61056,
        "search" to 62283,
        "diagnostics" to 984629,
        "location" to 61843,
        "detachIdentity" to 63627,
        "detachReinitialize" to 62998,
        "newSession" to 62293,
        "spotDefinitions" to 62291,
        "serverEvents" to 61284,
        "serverContent" to 61280,
    )

    /** Per-icon color token, matching the reference app's shared/features/manifest.json "color" field. */
    private val COLOR_TOKENS = mapOf(
        "initialize" to "amber",
        "events" to "amber",
        "disable" to "light",
        "resetDeviceId" to "primary",
        "config" to "muted",
        "debug" to "muted",
        "profile" to "primary",
        "notifications" to "secondary",
        "content" to "purple",
        "search" to "green",
        "diagnostics" to "primary",
        "location" to "green",
        "detachIdentity" to "amber",
        "detachReinitialize" to "danger",
        "newSession" to "secondary",
        "spotDefinitions" to "green",
        "serverEvents" to "secondary",
        "serverContent" to "purple",
    )

    fun glyph(id: String): String =
        String(Character.toChars(requireNotNull(CODEPOINTS[id]) { "Unknown icon id: $id" }))

    fun colorToken(id: String): String = COLOR_TOKENS[id] ?: "primary"
}
