import AgentSpeedCore

/// One optional readout in the slot after the speed rings, without changing quota or balance settings.
struct StatusItemAccessory: Equatable {
    static let balances = "balance"
    static let off = "off"

    enum Period: String, CaseIterable, Identifiable {
        case automatic, fiveHour, sevenDay

        var id: String { rawValue }
        var titleKey: String { "settings.bar.accessory.period." + rawValue }

        func select(_ lines: [SourceQuotaLine]) -> SourceQuotaLine? {
            switch self {
            case .automatic: lines.first
            case .fiveHour: lines.first { $0.kind == .fiveHour }
            case .sevenDay: lines.first { $0.kind == .sevenDay }
            }
        }
    }

    enum Display: Equatable {
        case balance(String)
        case quota(percent: Int?)

        var text: String {
            switch self {
            case .balance(let text): return text
            case .quota(let percent): return percent.map { String($0) } ?? "—"
            }
        }
    }

    var display: Display
    var spoken: String

    static func choice(_ raw: String?, sources: [SourceKind]) -> String {
        guard let raw else { return balances }
        return raw == off || sources.contains(where: { $0.rawValue == raw }) ? raw : balances
    }

    static func readout(selection: String, balanceText: @autoclosure () -> String?,
                        quota: (SourceKind) -> StatusItemAccessory?) -> StatusItemAccessory? {
        if selection == off { return nil }
        if let source = SourceKind(rawValue: selection) { return quota(source) }
        return balanceText().map { StatusItemAccessory(display: .balance($0), spoken: $0) }
    }

    static func quota(name: String, line: SourceQuotaLine?) -> StatusItemAccessory {
        let spoken = line.map { "\(name), \($0.spoken)" } ?? "\(name) —"
        return .init(display: .quota(percent: line?.percent), spoken: spoken)
    }
}

extension AppModel {
    var statusItemAccessory: StatusItemAccessory? {
        StatusItemAccessory.readout(selection: settings.barAccessory,
                                    balanceText: subscriptionBalances.showsMenuBar ? subscriptionBalances.menuBarTitle : nil) { source in
            let line = settings.barQuotaPeriod.select(quotaLines(source))
            return StatusItemAccessory.quota(name: l10n(source.titleKey), line: line)
        }
    }
}
