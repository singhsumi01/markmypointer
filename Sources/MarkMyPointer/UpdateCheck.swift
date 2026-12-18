import Foundation

/// Asks GitHub for the latest release. One unauthenticated GET; no account, token or identifier is sent.
enum UpdateCheck {
    struct Release {
        let version: String
        let page: URL
    }

    enum Outcome {
        case newer(Release)
        case upToDate
        case failed
    }

    /// Calls back on the main queue with what the latest release says about the running version.
    static func fetchLatest(current: String, completion: @escaping (Outcome) -> Void) {
        var request = URLRequest(url: AppInfo.latestReleaseAPI, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue(AppInfo.name, forHTTPHeaderField: "User-Agent")
        let session = URLSession(configuration: .ephemeral)
        session.dataTask(with: request) { data, response, _ in
            let outcome = parse(data: data, status: (response as? HTTPURLResponse)?.statusCode, current: current)
            DispatchQueue.main.async { completion(outcome) }
        }.resume()
    }

    /// Reads tag_name and html_url. The release page must be on github.com, or the result is a failure.
    static func parse(data: Data?, status: Int?, current: String) -> Outcome {
        guard status == 200, let data,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = json["tag_name"] as? String,
              let link = json["html_url"] as? String,
              let page = URL(string: link), page.host == "github.com" else { return .failed }
        let latest = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        guard isNewer(latest, than: current) else { return .upToDate }
        return .newer(Release(version: latest, page: page))
    }

    /// Compares dotted numbers such as 1.10.0 and 1.9.2 by value, not by text.
    static func isNewer(_ candidate: String, than current: String) -> Bool {
        let a = candidate.split(separator: ".").map { Int($0) ?? 0 }
        let b = current.split(separator: ".").map { Int($0) ?? 0 }
        for index in 0..<max(a.count, b.count) {
            let x = index < a.count ? a[index] : 0
            let y = index < b.count ? b[index] : 0
            if x != y { return x > y }
        }
        return false
    }
}
