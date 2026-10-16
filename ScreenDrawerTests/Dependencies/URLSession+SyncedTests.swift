//
//  URLSession+SyncedTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class URLSessionSyncedTests: XCTestCase {

    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: directory)
    }

    func test_synchronousDataTask_fileURL_returnsContents() throws {
        let file = directory.appendingPathComponent("data.txt")
        try Data("hello".utf8).write(to: file)

        let result = URLSession.shared.synchronousDataTask(with: URLRequest(url: file))

        XCTAssertEqual(result.data, Data("hello".utf8))
        XCTAssertEqual(result.response?.url, file)
        XCTAssertNil(result.error)
    }

    func test_synchronousDataTask_missingFile_returnsError() {
        let file = directory.appendingPathComponent("missing.txt")

        let result = URLSession.shared.synchronousDataTask(with: URLRequest(url: file))

        XCTAssertNil(result.data)
        XCTAssertEqual((result.error as? URLError)?.code, .fileDoesNotExist)
    }

    func test_synchronousDataTask_usesReceiverSession() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [AStubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        AStubURLProtocol.body = Data("stubbed".utf8)
        defer { session.invalidateAndCancel() }

        let result = session.synchronousDataTask(with: URLRequest(url: URL(string: "https://stub.invalid/x")!))

        XCTAssertEqual(result.data, Data("stubbed".utf8))
        XCTAssertEqual((result.response as? HTTPURLResponse)?.statusCode, 200)
        XCTAssertNil(result.error)
    }
}
