//
//  Logger.swift
//  BilibiliLive
//
//  Created by yicheng on 2022/12/9.
//

import CocoaLumberjackSwift
import Foundation

/// 只记录码与布尔量，绝不记录 access_key / SESSDATA 等凭据。
struct BiliDiagnostic: CustomStringConvertible {
    let endpoint: String
    let httpStatus: Int?
    let bizCode: Int?
    let hasWRid: Bool
    let cookieCount: Int
    let qn: Int?
    let attempt: Int

    var description: String {
        let path = URLComponents(string: endpoint)?.path ?? endpoint
        return "[request] \(path) http=\(httpStatus.map(String.init) ?? "-") biz=\(bizCode.map(String.init) ?? "-") w_rid=\(hasWRid) cookies=\(cookieCount) qn=\(qn.map(String.init) ?? "-") try=\(attempt)"
    }
}

class Logger {
    private static let fileLogger = DDFileLogger()
    private static let diagnosticLock = NSLock()
    private static var _lastDiagnostic = "尚无网络诊断"

    /// 最近一次请求诊断，供播放器 Debug 浮层显示。
    static var lastDiagnostic: String {
        diagnosticLock.lock()
        defer { diagnosticLock.unlock() }
        return _lastDiagnostic
    }

    static func record(endpoint: String,
                       httpStatus: Int?,
                       bizCode: Int?,
                       hasWRid: Bool,
                       cookieCount: Int,
                       qn: Int?,
                       attempt: Int)
    {
        let diagnostic = BiliDiagnostic(endpoint: endpoint,
                                        httpStatus: httpStatus,
                                        bizCode: bizCode,
                                        hasWRid: hasWRid,
                                        cookieCount: cookieCount,
                                        qn: qn,
                                        attempt: attempt)
        diagnosticLock.lock()
        _lastDiagnostic = diagnostic.description
        diagnosticLock.unlock()
        info("\(diagnostic)")
    }

    static func setup() {
        DDLog.add(DDOSLogger.sharedInstance)
        let dataFormatter = DateFormatter()
        dataFormatter.setLocalizedDateFormatFromTemplate("YYYY/MM/dd HH:mm:ss:SSS")
        fileLogger.logFormatter = DDLogFileFormatterDefault(dateFormatter: dataFormatter)
        fileLogger.rollingFrequency = 60 * 60 * 24 // 24 hours
        fileLogger.logFileManager.maximumNumberOfLogFiles = 2
        fileLogger.doNotReuseLogFiles = true
        fileLogger.maximumFileSize = 1024 * 1024 * 5
        DDLog.add(fileLogger)
    }

    static func debug(_ message: @autoclosure () -> DDLogMessageFormat,
                      file: StaticString = #file,
                      function: StaticString = #function,
                      line: UInt = #line)
    {
        DDLogDebug(message(), file: file, function: function, line: line)
    }

    static func info(_ message: @autoclosure () -> DDLogMessageFormat,
                     file: StaticString = #file,
                     function: StaticString = #function,
                     line: UInt = #line)
    {
        DDLogInfo(message(), file: file, function: function, line: line)
    }

    static func warn(_ message: @autoclosure () -> DDLogMessageFormat,
                     file: StaticString = #file,
                     function: StaticString = #function,
                     line: UInt = #line)
    {
        DDLogWarn(message(), file: file, function: function, line: line)
    }

    static func warn(_ error: Any,
                     file: StaticString = #file,
                     function: StaticString = #function,
                     line: UInt = #line)
    {
        DDLogWarn("\(error)", file: file, function: function, line: line)
    }

    static func latestLogPath() -> String? {
        fileLogger.logFileManager.sortedLogFilePaths.first
    }

    static func oldestLogPath() -> String? {
        fileLogger.logFileManager.sortedLogFilePaths.last
    }
}
