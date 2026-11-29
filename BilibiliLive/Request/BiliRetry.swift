//
//  BiliRetry.swift
//  BilibiliLive
//
//  幂等 GET 的有限重试：指数退避 + 抖动，避免 412/429/5xx 时把失败直接抛给 UI。
//

import Foundation

enum BiliRetry {
    struct Policy {
        let maxAttempts: Int
        let baseDelay: TimeInterval
        let maxDelay: TimeInterval

        static let `default` = Policy(maxAttempts: 3, baseDelay: 0.5, maxDelay: 4)
    }

    static func run<T>(policy: Policy = .default,
                       operation: () async throws -> T) async throws -> T
    {
        var attempt = 0
        while true {
            attempt += 1
            do {
                return try await operation()
            } catch let error as RequestError {
                guard error.isRetryable, attempt < policy.maxAttempts else {
                    throw error
                }
                let exponential = min(policy.baseDelay * pow(2, Double(attempt - 1)), policy.maxDelay)
                let delay = exponential * (0.8 + 0.4 * Double.random(in: 0...1))
                try await Task.sleep(nanoseconds: UInt64(max(0, delay) * 1_000_000_000))
            }
        }
    }
}
