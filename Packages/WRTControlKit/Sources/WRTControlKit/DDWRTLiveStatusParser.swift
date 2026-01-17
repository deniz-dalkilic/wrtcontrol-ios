import Foundation
// MARK: - Parser (Logic)

public enum DDWRTLiveStatusParser {
    
    /// Parses DD-WRT `Status_Router.live.asp` output
    public static func parse(_ text: String) -> DDWRTLiveStatus {
        var status = DDWRTLiveStatus()

        let pairs = extractPairs(from: text)
        
        for (key, value) in pairs {
            let cleanValue = value.nilIfEmpty
            
            switch key {
            case "router_time":
                status.routerTime = cleanValue

            case "clkfreq":
                status.clockText = cleanValue
                status.clockMHz = parseClockMHz(value)

            case "uptime":
                status.uptimeRaw = cleanValue
                let (human, loads) = parseUptime(value)
                status.uptimeHuman = human
                status.loadAverages = loads

            case "ip_conntrack":
                status.ipConntrack = Int(value.trimmingCharacters(in: .whitespacesAndNewlines))

            case "voltage":
                status.voltage = cleanValue

            case "ipinfo":
                status.wanIP = parseWanIP(value)

            case "nvram":
                let (used, total) = parseNvram(value)
                status.nvramUsedKiB = used
                status.nvramTotalKiB = total

            case "mem_info":
                status.mem = parseMemInfo(value)

            default:
                continue
            }
        }

        return status
    }

    // MARK: - Field Parsers

    private static func parseClockMHz(_ s: String) -> Int? {
        if let start = s.firstIndex(of: "("), let end = s.firstIndex(of: ")"), start < end {
            let inside = s[s.index(after: start)..<end]
            return Int(inside.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return firstInt(in: s)
    }

    private static func parseUptime(_ s: String) -> (uptimeHuman: String?, loads: DDWRTLiveStatus.LoadAverage?) {
        // Example: " 12:27:46 up 20:36, load average: 0.00, 0.01, 0.04"
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)

        var uptimeHuman: String?
        var loads: DDWRTLiveStatus.LoadAverage?

        if let upRange = trimmed.range(of: " up ") {
            let afterUp = trimmed[upRange.upperBound...]
            let parts = afterUp.split(separator: ",", maxSplits: 1, omittingEmptySubsequences: true)
            
            uptimeHuman = parts.first.map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }

            if let loadRange = trimmed.range(of: "load average:") {
                let afterLoad = trimmed[loadRange.upperBound...]
                let nums = afterLoad.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                
                if nums.count >= 3,
                   let m1 = Double(nums[0]),
                   let m5 = Double(nums[1]),
                   let m15 = Double(nums[2]) {
                    loads = DDWRTLiveStatus.LoadAverage(min1: m1, min5: m5, min15: m15)
                }
            }
        }
        return (uptimeHuman, loads)
    }

    private static func parseWanIP(_ s: String) -> String? {
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if let range = trimmed.range(of: "IP:") {
            return trimmed[range.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        }
        return trimmed.nilIfEmpty
    }

    private static func parseNvram(_ s: String) -> (usedKiB: Int?, totalKiB: Int?) {
        let ints = allInts(in: s)
        if ints.count >= 2 { return (ints[0], ints[1]) }
        return (nil, nil)
    }

    private static func parseMemInfo(_ raw: String) -> DDWRTLiveStatus.MemInfo {
        let tokens = extractQuotedTokens(raw)
        func intAfter(_ label: String) -> Int? {
            guard let idx = tokens.firstIndex(of: label), idx + 1 < tokens.count else { return nil }
            return Int(tokens[idx + 1])
        }

        return .init(
            totalKB: intAfter("MemTotal:"),
            freeKB: intAfter("MemFree:"),
            buffersKB: intAfter("Buffers:"),
            cachedKB: intAfter("Cached:")
        )
    }

    // MARK: - Utilities (Regex & String)

    private static func extractPairs(from text: String) -> [(String, String)] {
        // Matches: {some_key::some_value}
        let pattern = #"\{([^:}]+)::([^}]*)\}"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return [] }
        let ns = text as NSString
        let matches = regex.matches(in: text, options: [], range: NSRange(location: 0, length: ns.length))

        return matches.compactMap { m in
            guard m.numberOfRanges == 3 else { return nil }
            return (ns.substring(with: m.range(at: 1)), ns.substring(with: m.range(at: 2)))
        }
    }

    private static func extractQuotedTokens(_ s: String) -> [String] {
        var out: [String] = []
        var current = ""
        var inQuote = false

        for ch in s {
            if ch == "'" {
                if inQuote { out.append(current); current = "" }
                inQuote.toggle()
            } else if inQuote {
                current.append(ch)
            }
        }
        return out
    }

    private static func firstInt(in s: String) -> Int? {
        allInts(in: s).first
    }

    private static func allInts(in s: String) -> [Int] {
        let pattern = #"\d+"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = s as NSString
        let matches = regex.matches(in: s, range: NSRange(location: 0, length: ns.length))
        return matches.compactMap { Int(ns.substring(with: $0.range)) }
    }
}

// MARK: - Extensions

private extension String {
    var nilIfEmpty: String? {
        let t = trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }
}
