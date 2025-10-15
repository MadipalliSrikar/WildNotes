//
//  StreamJoiner.swift
//  Wild Notes
//
//  Created by Srikar Madipalli on 9/12/25.
//

import Foundation

final class StreamJoiner {
    private let noSpaceBefore: CharacterSet = CharacterSet(charactersIn: ".,!?:;%)”’")
    private let noSpaceAfter: CharacterSet  = CharacterSet(charactersIn: "“‘($")

    func append(to existing: inout String, delta raw: String) {
        let delta = raw.replacingOccurrences(of: "\n", with: " ")
                         .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)

        guard !delta.isEmpty else { return }

        let endsWithSpace = existing.last?.isWhitespace ?? true
        let deltaStarts   = delta.first.map { String($0) } ?? ""

        let shouldSkipSpaceBefore =
            (deltaStarts.unicodeScalars.first.map { noSpaceBefore.contains($0) } ?? false) ||
            endsWithSpace ||
            existing.isEmpty

        if !shouldSkipSpaceBefore {
            existing.append(" ")
        }
        existing.append(delta)
    }
}
