// Canvaz/Canvas/CanvasService.swift
import Foundation

actor CanvasService {
    private var cache: [String: URL] = [:]

    // MARK: - Public API

    func fetchCanvasURL(trackURI: String, accessToken: String) async -> URL? {
        if let cached = cache[trackURI] { return cached }

        let requestData = Self.buildRequest(trackURI: trackURI)
        var request = URLRequest(url: URL(string: "https://spclient.wg.spotify.com/canvaz-cache/v0/canvases")!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/x-protobuf", forHTTPHeaderField: "Content-Type")
        request.setValue("application/x-protobuf", forHTTPHeaderField: "Accept")
        request.httpBody = requestData

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let urlString = Self.parseResponse(data),
              let url = URL(string: urlString)
        else { return nil }

        cache[trackURI] = url
        return url
    }

    func clearCache() { cache.removeAll() }

    // Exposed for tests
    func cachedURL(for trackURI: String) -> URL? { cache[trackURI] }
    func setCached(url: URL, for trackURI: String) { cache[trackURI] = url }

    // MARK: - Protobuf encode

    static func buildRequest(trackURI: String) -> Data {
        let uriData = Data(trackURI.utf8)
        let trackMsg = encodeField(number: 1, data: uriData)
        return encodeField(number: 1, data: trackMsg)
    }

    private static func encodeField(number: Int, data: Data) -> Data {
        let tag = UInt8((number << 3) | 2)  // wire type 2 = length-delimited
        var result = Data([tag])
        result.append(contentsOf: encodeVarint(data.count))
        result.append(data)
        return result
    }

    private static func encodeVarint(_ value: Int) -> [UInt8] {
        var v = value, bytes: [UInt8] = []
        repeat {
            var byte = UInt8(v & 0x7F)
            v >>= 7
            if v != 0 { byte |= 0x80 }
            bytes.append(byte)
        } while v != 0
        return bytes
    }

    // MARK: - Protobuf decode

    static func parseResponse(_ data: Data) -> String? {
        var offset = 0
        while offset < data.count {
            guard let (tag, tagLen) = readVarint(data, at: offset) else { break }
            offset += tagLen
            let fieldNumber = Int(tag >> 3)
            let wireType = Int(tag & 0x07)
            guard wireType == 2,
                  let (length, lenLen) = readVarint(data, at: offset) else { break }
            offset += lenLen
            let end = offset + Int(length)
            guard end <= data.count else { break }
            let fieldData = Data(data[offset..<end])
            offset = end
            if fieldNumber == 1, let url = parseCanvasMessage(fieldData) {
                return url
            }
        }
        return nil
    }

    private static func parseCanvasMessage(_ data: Data) -> String? {
        var offset = 0
        while offset < data.count {
            guard let (tag, tagLen) = readVarint(data, at: offset) else { break }
            offset += tagLen
            let fieldNumber = Int(tag >> 3)
            let wireType = Int(tag & 0x07)
            guard wireType == 2,
                  let (length, lenLen) = readVarint(data, at: offset) else { break }
            offset += lenLen
            let end = offset + Int(length)
            guard end <= data.count else { break }
            let fieldData = Data(data[offset..<end])
            offset = end
            if fieldNumber == 2 {
                return String(data: fieldData, encoding: .utf8)
            }
        }
        return nil
    }

    private static func readVarint(_ data: Data, at start: Int) -> (UInt64, Int)? {
        var result: UInt64 = 0, shift = 0, i = start
        while i < data.count {
            let byte = data[i]; i += 1
            result |= UInt64(byte & 0x7F) << shift
            shift += 7
            if byte & 0x80 == 0 { return (result, i - start) }
        }
        return nil
    }

    // MARK: - Test helpers

    static func buildMockResponse(canvasURL: String) -> Data {
        let urlData = Data(canvasURL.utf8)
        let canvasMsg = encodeField(number: 2, data: urlData)
        return encodeField(number: 1, data: canvasMsg)
    }
}
