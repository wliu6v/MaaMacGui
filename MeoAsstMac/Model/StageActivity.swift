//
//  StageActivity.swift
//  MAA
//
//  Created by hguandl on 2026/9/11.
//

import Foundation

struct StageActivityContext {
    let channel: MAAClientChannel
    let activities: MAAStageActivity?
}

extension StageActivityContext {
    func resourceCollectionStageIsOpen(at date: Date, in weekdays: [Int]?) -> Bool {
        if activities?.resourceCollection?.isOpen(at: date) == true {
            return true
        }
        if let weekdays, !weekdays.contains(channel.calendar.weekday(for: date)) {
            return false
        }
        return true
    }
}

extension MAAStageActivity {
    func openSideStoryRows(at date: Date, dropNames: [String: String]) -> [(code: String, drop: String)] {
        sideStoryStages(at: date, dropNames: dropNames).map { item in
            let code = item.activity.isEmpty ? item.display : "\(item.display)（\(item.activity)）"
            return (code, item.drop)
        }
    }

    func sideStoryChoices(at date: Date, dropNames: [String: String]) -> [FightStageChoice] {
        var seen = Set<String>()
        return sideStoryStages(at: date, dropNames: dropNames).compactMap { item in
            guard seen.insert(item.value).inserted else { return nil }
            let label: String
            if item.activity.isEmpty {
                label = item.drop.isEmpty ? item.display : "\(item.display) · \(item.drop)"
            } else if item.drop.isEmpty {
                label = "\(item.activity) · \(item.display)"
            } else {
                label = "\(item.activity) · \(item.display) · \(item.drop)"
            }
            return FightStageChoice(value: item.value, label: label)
        }
    }

    private func sideStoryStages(at date: Date, dropNames: [String: String]) -> [(
        activity: String, display: String, value: String, drop: String
    )] {
        guard let sideStoryStage else { return [] }
        let groups = sideStoryStage.values.compactMap { group -> (Date, String, [Stage])? in
            guard let period = group.Activity, period.contains(date) else { return nil }
            let stages = group.Stages ?? []
            guard !stages.isEmpty else { return nil }
            let name = period.StageName ?? period.Tip ?? ""
            return (period.openedAt, name, stages)
        }
        .sorted { $0.0 < $1.0 }

        var rows: [(activity: String, display: String, value: String, drop: String)] = []
        for (_, name, stages) in groups {
            for stage in stages {
                guard let value = stage.Value ?? stage.Display, !value.isEmpty else { continue }
                let display = stage.Display ?? value
                rows.append((name, display, value, Self.materialName(drop: stage.Drop, names: dropNames)))
            }
        }
        return rows
    }

    static func materialName(drop: String?, names: [String: String]) -> String {
        guard let drop, !drop.isEmpty else { return "" }
        if drop.allSatisfy(\.isNumber), let name = names[drop], !name.isEmpty {
            return name
        }
        return drop
    }
}
