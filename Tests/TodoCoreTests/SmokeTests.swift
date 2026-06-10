import XCTest
@testable import TodoCore

final class SmokeTests: XCTestCase {
    func testCoreName() {
        XCTAssertEqual(TodoCore.name, "TodoCore")
    }
}
