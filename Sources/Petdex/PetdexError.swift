import Foundation

public enum PetdexError: Error, Equatable, LocalizedError, Sendable {
    case invalidResponse
    case requestFailed(statusCode: Int, body: String?)

    public var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Petdex returned an invalid response."
        case let .requestFailed(statusCode, body):
            if let body, body.isEmpty == false {
                return "Petdex request failed with status \(statusCode): \(body)"
            }
            return "Petdex request failed with status \(statusCode)."
        }
    }
}
