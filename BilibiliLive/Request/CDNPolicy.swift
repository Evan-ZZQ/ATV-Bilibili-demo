//
//  CDNPolicy.swift
//  BilibiliLive
//
//  国内/海外双网络下的 CDN 选线策略。
//  只从 B 站 playurl 已返回的候选 host 中选择，绝不把带签名的 URL 改写到陌生域名。
//

import Foundation

enum CDNPolicy {
    /// 去掉端口并统一大小写，便于和用户填写的 host 比较。
    static func normalizedHost(_ host: String) -> String {
        let lower = host.lowercased()
        return lower.split(separator: ":").first.map(String.init) ?? lower
    }

    static func host(from urlString: String) -> String? {
        guard let host = URLComponents(string: urlString)?.host else { return nil }
        return normalizedHost(host)
    }

    /// B 站官方媒体域名白名单。手动指定 host 时必须通过，避免签名 URL 泄露给第三方。
    static func isOfficialMediaHost(_ host: String) -> Bool {
        let normalized = normalizedHost(host)
        let allowedSuffixes = [
            ".bilivideo.com",
            ".bilibili.com",
            ".biliapi.com",
            ".biliapi.net",
            ".bili.cn",
        ]
        return allowedSuffixes.contains { normalized.hasSuffix($0) }
    }

    /// 用户在设置里填写的 host 必须出现在当前流的候选列表中才生效。
    static func manualHost(from candidates: [String]) -> String? {
        let configured = Settings.preferredCDNHost.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !configured.isEmpty else { return nil }

        let wanted = normalizedHost(configured)
        guard isOfficialMediaHost(wanted) else {
            Logger.warn("[cdn] 手动 host 不在官方域名白名单内: \(wanted)")
            return nil
        }
        guard candidates.contains(where: { host(from: $0) == wanted }) else {
            Logger.warn("[cdn] 手动 host 不在当前候选列表中: \(wanted)")
            return nil
        }
        return wanted
    }

    /// PCDN 永远垫底，其余保持 API 返回顺序，由动态测速决定。
    static func rankedCandidates(_ urls: [String]) -> [String] {
        urls.enumerated().sorted { lhs, rhs in
            let lhsTier = BVideoUrlUtils.isPCDN(lhs.element) ? 1 : 0
            let rhsTier = BVideoUrlUtils.isPCDN(rhs.element) ? 1 : 0
            if lhsTier != rhsTier {
                return lhsTier < rhsTier
            }
            return lhs.offset < rhs.offset
        }.map(\.element)
    }
}
