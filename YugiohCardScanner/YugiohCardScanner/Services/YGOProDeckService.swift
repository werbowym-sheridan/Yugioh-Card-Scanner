import Foundation

/// Service for interacting with YGOProDeck API
final class YGOProDeckService {
    static let shared = YGOProDeckService()

    private let baseURL = "https://db.ygoprodeck.com/api/v7"
    private let session: URLSession

    // Rate limiting: 20 requests per second
    private let rateLimiter = RateLimiter(maxRequests: 20, per: 1.0)

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.waitsForConnectivity = true
        self.session = URLSession(configuration: config)
    }

    /// Search for a card by exact name
    func searchCard(name: String) async throws -> CardDTO? {
        try await rateLimiter.execute {
            try await self.fetchCard(byName: name)
        }
    }

    /// Search for a card using fuzzy name matching
    func searchCardFuzzy(name: String) async throws -> [CardDTO] {
        try await rateLimiter.execute {
            try await self.fetchCardsFuzzy(byName: name)
        }
    }

    /// Fetch card by ID
    func fetchCard(byID id: String) async throws -> CardDTO? {
        try await rateLimiter.execute {
            try await self.fetchCardByID(id)
        }
    }

    /// Download card image
    func downloadImage(from urlString: String) async throws -> Data {
        guard let url = URL(string: urlString) else {
            throw YGOProDeckError.invalidURL
        }

        let (data, response) = try await session.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw YGOProDeckError.networkError
        }

        return data
    }

    // MARK: - Private Methods

    private func fetchCard(byName name: String) async throws -> CardDTO? {
        let endpoint = "/cardinfo.php"
        let queryItems = [URLQueryItem(name: "name", value: name)]

        let response: YGOProDeckResponse = try await performRequest(
            endpoint: endpoint,
            queryItems: queryItems
        )

        return response.data.first
    }

    private func fetchCardsFuzzy(byName name: String) async throws -> [CardDTO] {
        let endpoint = "/cardinfo.php"
        let queryItems = [URLQueryItem(name: "fname", value: name)]

        let response: YGOProDeckResponse = try await performRequest(
            endpoint: endpoint,
            queryItems: queryItems
        )

        return response.data
    }

    private func fetchCardByID(_ id: String) async throws -> CardDTO? {
        let endpoint = "/cardinfo.php"
        let queryItems = [URLQueryItem(name: "id", value: id)]

        let response: YGOProDeckResponse = try await performRequest(
            endpoint: endpoint,
            queryItems: queryItems
        )

        return response.data.first
    }

    private func performRequest<T: Decodable>(
        endpoint: String,
        queryItems: [URLQueryItem]
    ) async throws -> T {
        guard var urlComponents = URLComponents(string: baseURL + endpoint) else {
            throw YGOProDeckError.invalidURL
        }

        urlComponents.queryItems = queryItems

        guard let url = urlComponents.url else {
            throw YGOProDeckError.invalidURL
        }

        let (data, response) = try await session.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw YGOProDeckError.networkError
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw YGOProDeckError.httpError(statusCode: httpResponse.statusCode)
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw YGOProDeckError.decodingError(error)
        }
    }
}

// MARK: - Rate Limiter

actor RateLimiter {
    private let maxRequests: Int
    private let timeWindow: TimeInterval
    private var requestTimes: [Date] = []

    init(maxRequests: Int, per timeWindow: TimeInterval) {
        self.maxRequests = maxRequests
        self.timeWindow = timeWindow
    }

    func execute<T>(_ operation: @Sendable () async throws -> T) async throws -> T {
        await waitIfNeeded()
        requestTimes.append(Date())
        return try await operation()
    }

    private func waitIfNeeded() async {
        let now = Date()
        let cutoffTime = now.addingTimeInterval(-timeWindow)

        // Remove old request times
        requestTimes.removeAll { $0 < cutoffTime }

        // If we've hit the limit, wait
        if requestTimes.count >= maxRequests, let oldestRequest = requestTimes.first {
            let waitTime = timeWindow - now.timeIntervalSince(oldestRequest)
            if waitTime > 0 {
                try? await Task.sleep(nanoseconds: UInt64(waitTime * 1_000_000_000))
            }
        }
    }
}

// MARK: - Errors

enum YGOProDeckError: LocalizedError {
    case invalidURL
    case networkError
    case httpError(statusCode: Int)
    case decodingError(Error)
    case cardNotFound

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .networkError:
            return "Network error occurred"
        case .httpError(let statusCode):
            return "HTTP error: \(statusCode)"
        case .decodingError(let error):
            return "Decoding error: \(error.localizedDescription)"
        case .cardNotFound:
            return "Card not found"
        }
    }
}
