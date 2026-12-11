package com.example.ci360simple

import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

enum class MessageKind { PUSH, IN_APP }
enum class MessageStatus { ACTION, DISMISSED }

data class MessageEntry(
    val kind: MessageKind,
    val status: MessageStatus,
    val time: String,
    val link: String? = null,
)

/** In-memory inbox of CI 360 mobile-messaging callbacks (push + in-app), shown on the
 * Notifications screen. Mirrors the reference app's MessageInboxStore (capacity 100). */
class MessageInboxStore(private val capacity: Int = 100) {
    private val entries = ArrayDeque<MessageEntry>()
    private val timeFormat = SimpleDateFormat("HH:mm:ss", Locale.US)

    fun add(kind: MessageKind, status: MessageStatus, link: String? = null) {
        entries.addFirst(MessageEntry(kind, status, timeFormat.format(Date()), link))
        while (entries.size > capacity) entries.removeLast()
    }

    fun snapshot(): List<MessageEntry> = entries.toList()

    fun clear() = entries.clear()
}
