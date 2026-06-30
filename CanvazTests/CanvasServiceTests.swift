// CanvazTests/CanvasServiceTests.swift
import Foundation
import Testing
@testable import Canvaz

@Suite("CanvasService")
struct CanvasServiceTests {

    // MARK: - Protobuf encoding

    @Test func encodesTrackURIAsProtobuf() {
        let uri = "spotify:track:4uLU6hMCjMI75M1A2tKUQC"
        let data = CanvasService.buildRequest(trackURI: uri)

        // Outer field 1 (tracks), wire type 2: tag byte = 0x0a
        #expect(data.first == 0x0a)
        #expect(data.count > uri.utf8.count)
    }

    @Test func decodesCanvasURLFromProtobuf() {
        let url = "https://i.scdn.co/video/ab67616d00001e02test.mp4"
        let responseData = CanvasService.buildMockResponse(canvasURL: url)
        let parsed = CanvasService.parseResponse(responseData)
        #expect(parsed == url)
    }

    @Test func returnsNilForEmptyResponse() {
        let parsed = CanvasService.parseResponse(Data())
        #expect(parsed == nil)
    }

    // MARK: - Caching

    @Test func cacheHitReturnsCachedURL() async {
        let service = CanvasService()
        await service.setCached(url: URL(string: "https://example.com/canvas.mp4")!,
                               for: "spotify:track:abc123")
        let result = await service.cachedURL(for: "spotify:track:abc123")
        #expect(result?.absoluteString == "https://example.com/canvas.mp4")
    }

    @Test func cacheMissReturnsNil() async {
        let service = CanvasService()
        let result = await service.cachedURL(for: "spotify:track:notcached")
        #expect(result == nil)
    }
}
