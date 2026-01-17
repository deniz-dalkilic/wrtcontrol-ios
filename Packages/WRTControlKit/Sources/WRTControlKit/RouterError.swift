//
//  RouterError.swift
//  WRTControlKit
//
//  Created by Deniz Dalkılıç on 15.01.2026.
//

import Foundation

public enum RouterError: Error, LocalizedError, Sendable {
    case invalidURL(String)
    case nonHTTPResponse
    case httpError(statusCode: Int, url: URL, bodyPreview: String)

    public var errorDescription: String? {
        switch self {
        case .invalidURL(let input):
            return "Invalid URL: \(input)"
        case .nonHTTPResponse:
            return "Non-HTTP response."
        case .httpError(let statusCode, let url, let bodyPreview):
            return "HTTP \(statusCode) from \(url.absoluteString)\nPreview: \(bodyPreview)"
        }
    }
}
