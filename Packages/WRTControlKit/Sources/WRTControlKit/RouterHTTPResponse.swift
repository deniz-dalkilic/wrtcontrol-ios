//
//  RouterHTTPResponse.swift
//  WRTControlKit
//
//  Created by Deniz Dalkılıç on 15.01.2026.
//

import Foundation

public struct RouterHTTPResponse: Sendable {
    public let requestURL: URL
    public let finalURL: URL
    public let statusCode: Int
    public let headers: [AnyHashable: Any]
    public let body: String

    public init(
        requestURL: URL,
        finalURL: URL,
        statusCode: Int,
        headers: [AnyHashable: Any],
        body: String
    ) {
        self.requestURL = requestURL
        self.finalURL = finalURL
        self.statusCode = statusCode
        self.headers = headers
        self.body = body
    }
}
