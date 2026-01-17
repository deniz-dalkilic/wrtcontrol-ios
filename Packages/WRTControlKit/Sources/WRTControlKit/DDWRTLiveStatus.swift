import Foundation

// MARK: - Model (Data Structure)

public struct DDWRTLiveStatus: Sendable, Equatable {
    public var routerTime: String?
    public var clockText: String?
    public var clockMHz: Int?
    public var uptimeRaw: String?
    public var uptimeHuman: String?
        public var loadAverages: LoadAverage?
    
    public var ipConntrack: Int?
    public var voltage: String?
    public var wanIP: String?
    public var nvramUsedKiB: Int?
    public var nvramTotalKiB: Int?
    public var mem: MemInfo?

    public init() {}

    // MARK: - Sub-Structs

    public struct LoadAverage: Sendable, Equatable {
        public let min1: Double   // "one" yerine min1 daha açıklayıcı
        public let min5: Double
        public let min15: Double

        public init(min1: Double, min5: Double, min15: Double) {
            self.min1 = min1
            self.min5 = min5
            self.min15 = min15
        }
    }

    public struct MemInfo: Sendable, Equatable {
        public let totalKB: Int?
        public let freeKB: Int?
        public let buffersKB: Int?
        public let cachedKB: Int?

        // Computed property: Veri tutmaz, var olan veriden hesaplar
        public var usedKB: Int? {
            guard let totalKB, let freeKB else { return nil }
            return max(0, totalKB - freeKB)
        }

        public init(totalKB: Int?, freeKB: Int?, buffersKB: Int?, cachedKB: Int?) {
            self.totalKB = totalKB
            self.freeKB = freeKB
            self.buffersKB = buffersKB
            self.cachedKB = cachedKB
        }
    }
}
