package com.example.ci360simple

import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URI
import java.net.URLEncoder
import java.time.Instant

data class ServerConfig(val gatewayHost: String, val externalTenantId: String, val bearerToken: String)

data class ServerResponse(val status: Int, val contentType: String, val body: String)

/** URL building and request-body shaping for CI 360's server-side REST gateway.
 * Mirrors the reference app's ServerSide.kt (visitor events + content endpoints only --
 * this app doesn't need the identity-attach/detach or known-user variants). */
object ServerSideContract {
    fun validate(config: ServerConfig): String? = when {
        config.gatewayHost.isBlank() -> "Gateway Host is required."
        config.externalTenantId.isBlank() -> "External Tenant ID is required."
        config.bearerToken.isBlank() -> "Bearer Token is required."
        else -> null
    }

    private fun gateway(host: String) = host.trim().trimEnd('/')
    private fun segment(value: String): String = URLEncoder.encode(value.trim(), "UTF-8")

    fun visitorEventsUrl(config: ServerConfig, visitorId: String) =
        "${gateway(config.gatewayHost)}/t/events/e/${segment(config.externalTenantId)}/${segment(visitorId)}"

    fun contentUrl(config: ServerConfig, idType: String, idValue: String, spotKey: String) =
        "${gateway(config.gatewayHost)}/t/content/${segment(config.externalTenantId)}/id_type=${segment(idType)}/id_value=${segment(idValue)}/spotkey=${segment(spotKey)}"

    fun loadEvent(uri: String, appId: String): String {
        val event = JSONObject()
        event.put("eventName", "load")
        event.put("channel", "mobile")
        event.put("uri", uri.trim())
        event.put("clientTime", Instant.now().toString())
        event.put("mobile", JSONObject().put("appId", appId.trim()))
        return event.toString()
    }
}

/** Plain HttpURLConnection client -- no OkHttp/Retrofit, matching the reference app and this
 * project's no-extra-dependencies style. Always call from a background thread. */
class ServerSideClient {
    fun sendVisitorEvent(config: ServerConfig, visitorId: String, uri: String, appId: String): ServerResponse =
        request(
            "POST",
            ServerSideContract.visitorEventsUrl(config, visitorId),
            config,
            ServerSideContract.loadEvent(uri, appId),
            "application/x-ndjson",
        )

    fun fetchContent(config: ServerConfig, idType: String, idValue: String, spotKey: String): ServerResponse =
        request("GET", ServerSideContract.contentUrl(config, idType, idValue, spotKey), config)

    private fun request(
        method: String,
        url: String,
        config: ServerConfig,
        body: String? = null,
        contentType: String? = null,
    ): ServerResponse {
        val connection = URI(url).toURL().openConnection() as HttpURLConnection
        return try {
            connection.requestMethod = method
            connection.connectTimeout = 15_000
            connection.readTimeout = 20_000
            connection.setRequestProperty("Accept", "application/json, text/html, */*")
            connection.setRequestProperty("Authorization", "Bearer ${config.bearerToken.trim()}")
            if (body != null) {
                connection.doOutput = true
                connection.setRequestProperty("Content-Type", contentType ?: "application/json")
                connection.outputStream.bufferedWriter().use { it.write(body) }
            }
            val status = connection.responseCode
            val stream = if (status in 200..299) connection.inputStream else connection.errorStream
            val responseBody = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
            ServerResponse(status, connection.contentType.orEmpty(), responseBody)
        } finally {
            connection.disconnect()
        }
    }
}
