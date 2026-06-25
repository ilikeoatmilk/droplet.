// CanvazTests/CanvazTests.swift
import Testing

@Suite("Canvaz smoke tests")
struct CanvazTests {
    @Test func appTargetExists() {
        #expect(true)
    }
}
