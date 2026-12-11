import Foundation

struct ServerConfig {
    var gatewayHost: String
    var externalTenantId: String
    var bearerToken: String
}

struct ServerResponse {
    let status: Int
    let contentType: String
    let body: String
}

/// URL building and request-body shaping for CI 360's server-side REST gateway. Ports the
/// Android app's ServerSide.kt (visitor events + content endpoints only).
enum ServerSideContract {
    static func validate(_ config: ServerConfig) -> String? {
        if config.gatewayHost.isEmpty { return "Gateway Host is required." }
        if config.externalTenantId.isEmpty { return "External Tenant ID is required." }
        if config.bearerToken.isEmpty { return "Bearer Token is required." }
        return nil
    }

    private static func gateway(_ host: String) -> String {
        var trimmed = host.trimmingCharacters(in: .whitespaces)
        while trimmed.hasSuffix("/") { trimmed.removeLast() }
        return trimmed
    }

    private static func segment(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespaces)
            .addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? value
    }

    static func visitorEventsURL(_ config: ServerConfig, visitorId: String) -> String {
        "\(gateway(config.gatewayHost))/t/events/e/\(segment(config.externalTenantId))/\(segment(visitorId))"
    }

    static func contentURL(_ config: ServerConfig, idType: String, idValue: String, spotKey: String) -> String {
        "\(gateway(config.gatewayHost))/t/content/\(segment(config.externalTenantId))/id_type=\(segment(idType))/id_value=\(segment(idValue))/spotkey=\(segment(spotKey))"
    }

    static func loadEvent(uri: String, appId: String) -> String {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let event: [String: Any] = [
            "eventName": "load",
            "channel": "mobile",
            "uri": uri.trimmingCharacters(in: .whitespaces),
            "clientTime": iso.string(from: Date()),
            "mobile": ["appId": appId.trimmingCharacters(in: .whitespaces)],
        ]
        let data = (try? JSONSerialization.data(withJSONObject: event)) ?? Data()
        return String(data: data, encoding: .utf8) ?? "{}"
    }
}

/// Plain URLSession client, synchronous on a background thread -- matches the Android app's
/// bare HttpURLConnection client and this project's no-extra-dependencies style.
final class ServerSideClient {
    func sendVisitorEvent(config: ServerConfig, visitorId: String, uri: String, appId: String) throws -> ServerResponse {
        try request(
            method: "POST",
            url: ServerSideContract.visitorEventsURL(config, visitorId: visitorId),
            config: config,
            body: ServerSideContract.loadEvent(uri: uri, appId: appId),
            contentType: "application/x-ndjson"
        )
    }

    func fetchContent(config: ServerConfig, idType: String, idValue: String, spotKey: String) throws -> ServerResponse {
        try request(method: "GET", url: ServerSideContract.contentURL(config, idType: idType, idValue: idValue, spotKey: spotKey), config: config)
    }

    private func request(method: String, url: String, config: ServerConfig, body: String? = nil, contentType: String? = nil) throws -> ServerResponse {
        guard let requestURL = URL(string: url) else {
            return ServerResponse(status: 0, contentType: "", body: "Invalid URL: \(url)")
        }
        var request = URLRequest(url: requestURL)
        request.httpMethod = method
        request.timeoutInterval = 20
        request.setValue("application/json, text/html, */*", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(config.bearerToken.trimmingCharacters(in: .whitespaces))", forHTTPHeaderField: "Authorization")
        if let body {
            request.httpBody = body.data(using: .utf8)
            request.setValue(contentType ?? "application/json", forHTTPHeaderField: "Content-Type")
        }

        let semaphore = DispatchSemaphore(value: 0)
        var result: Result<ServerResponse, Error> = .failure(URLError(.unknown))
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error {
                result = .failure(error)
            } else if let http = response as? HTTPURLResponse {
                let responseBody = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                result = .success(ServerResponse(status: http.statusCode, contentType: http.value(forHTTPHeaderField: "Content-Type") ?? "", body: responseBody))
            } else {
                result = .failure(URLError(.badServerResponse))
            }
            semaphore.signal()
        }.resume()
        semaphore.wait()
        return try result.get()
    }
}
