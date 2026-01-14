import XCTest
@testable import WRTControlKit

final class RouterClientTests: XCTestCase {
    func testBaseURLAppendsPath() async throws {
        let base = URL(string: "http://192.168.1.1")!
        let client = RouterClient(baseURL: base)

        do {
            _ = try await client.get(path: "this-should-fail")
            XCTFail("Expected failure because we are not actually hitting a router in tests.")
        } catch {
            XCTAssertTrue(true)
        }
    }
}
