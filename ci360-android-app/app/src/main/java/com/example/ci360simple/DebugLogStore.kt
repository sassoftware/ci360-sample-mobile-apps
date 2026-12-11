package com.example.ci360simple

import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Mirrors the reference app's DebugLevel enum (shared/features manifest's "sdk" group debug-log route). */
enum class DebugLevel { INFO, DEBUG, SUCCESS, WARNING, ERROR }

data class DebugEntry(
    val id: Long,
    val time: String,
    val source: String,
    val level: DebugLevel,
    val message: String,
)

/** In-memory ring buffer of recent SDK/app actions, shown on the Debug Log screen. Main-thread only, like the reference store. */
class DebugLogStore(private val capacity: Int = 200) {
    private var nextId = 1L
    private val entries = ArrayDeque<DebugEntry>()
    private val timeFormat = SimpleDateFormat("HH:mm:ss", Locale.US)

    fun add(source: String, message: String, level: DebugLevel = DebugLevel.INFO) {
        entries.addFirst(DebugEntry(nextId++, timeFormat.format(Date()), source, level, message))
        while (entries.size > capacity) entries.removeLast()
    }

    fun snapshot(levels: Set<DebugLevel> = DebugLevel.entries.toSet()): List<DebugEntry> =
        entries.filter { it.level in levels }

    fun clear() = entries.clear()
}
