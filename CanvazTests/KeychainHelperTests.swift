// CanvazTests/KeychainHelperTests.swift
import Testing
@testable import Canvaz

@Suite("KeychainHelper")
struct KeychainHelperTests {
    let testKey = "test.canvaz.keychain.\(Int.random(in: 1000...9999))"

    @Test func roundTrip() throws {
        try KeychainHelper.save(testKey, value: "hello-token")
        let loaded = try KeychainHelper.load(testKey)
        #expect(loaded == "hello-token")
        try KeychainHelper.delete(testKey)
    }

    @Test func loadMissingReturnsNil() throws {
        let result = try? KeychainHelper.load("canvaz.nonexistent.key.xyz")
        #expect(result == nil)
    }

    @Test func deleteNonexistentDoesNotThrow() {
        #expect(throws: Never.self) {
            try KeychainHelper.delete("canvaz.nonexistent.key.xyz")
        }
    }
}
