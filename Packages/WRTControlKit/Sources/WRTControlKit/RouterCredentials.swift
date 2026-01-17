//
//  RouterCredentials.swift
//  WRTControlKit
//
//  Created by Deniz Dalkılıç on 15.01.2026.
//

import Foundation

public struct RouterCredentials: Sendable, Equatable {
    public let username: String
    public let password: String

    public init(username: String, password: String) {
        self.username = username
        self.password = password
    }

    public var isEmpty: Bool {
        username.isEmpty
    }
}
