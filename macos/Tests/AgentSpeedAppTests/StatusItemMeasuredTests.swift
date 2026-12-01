import AgentSpeedCore
import AppKit
import Testing
@testable import AgentSpeed

@Suite("Measured menu bar")
@MainActor
struct StatusItemMeasuredTests {
    @Test func tokensUseTwoRingsAndNeverDrawUnitsOrTTFTOutsideThem() throws {
        _ = NSApplication.shared
        let suite = "MeasuredMenuBar.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = AppModel(settings: AppSettings(defaults: defaults),
                             updates: UpdateController(configuration: .current(environment: [:]), store: UpdateStore(defaults: defaults)))
        model.subscriptionBalances = SubscriptionBalanceState(defaults: defaults, legacy: nil)
        model.subscriptionBalances.showsMenuBar = false
        model.settings.liveUnit = .tokens
        model.settings.barShowsUnit = true
        model.settings.barSecondary = false
        model.settings.barTraffic = .off
        model.settings.barIntelligence = false
        var snapshot = SpeedSnapshot.empty
        snapshot.live = Rate(output: 999)
        snapshot.intervalRates = MeasuredRateWindow(endedAtMs: 1000, sampleCount: 2, byAgent: ["a": Rate(output: 60), "b": Rate(output: 120)])
        snapshot.agents = [60.0, 120.0, 0.0].enumerated().map { index, speed in
            AgentStatus(id: "\(index)", source: .codex, project: "p", model: "m", phase: .generating,
                        isSubagent: false, live: Rate(output: speed), recentSpeed: 999, lastActivity: Date())
        }
        model.store.publishLive(snapshot)
        model.gauge.snap(to: 999, now: 0) // The readout must use the confirmed snapshot, not animated/predicted UI state.
        model.settings.barMode = .glyphValue
        let state = StatusItemState(model: model, time: 0)
        #expect(state.layout.tokenRings)
        #expect(state.value == "180" && state.averageValue == "90")
        #expect(state.layout.ttft == nil && state.layout.unit == nil)
        #expect(state.layout.length == StatusItemLayout.padding * 2 + StatusItemLayout.tokenRingDiameter * 2 + StatusItemLayout.tokenRingGap)
        #expect(!StatusItemState.needsFrames(model, at: 0))
        let size = NSSize(width: state.layout.length, height: state.layout.height)
        for dark in [false, true] {
            let bitmap = try #require(StatusItemArtist.render(state, dark: dark, size: size))
            let png = try #require(NSBitmapImageRep(cgImage: bitmap).representation(using: .png, properties: [:]))
            try png.write(to: URL(fileURLWithPath: "/tmp/agentspeed-paired-rings-\(dark ? "dark" : "light").png"))
        }
    }
    @Test func balanceSharesTheRingItemAndPrecedesOptionalBlocks() throws {
        _ = NSApplication.shared
        let suite = "BalanceAdjacency.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = AppModel(settings: AppSettings(defaults: defaults),
            updates: UpdateController(configuration: .current(environment: [:]), store: UpdateStore(defaults: defaults)))
        model.settings.liveUnit = .tokens
        model.settings.barSecondary = false
        model.settings.barTraffic = .off
        model.settings.barIntelligence = false
        model.subscriptionBalances = SubscriptionBalanceState(defaults: defaults, legacy: nil)
        model.subscriptionBalances.showsMenuBar = true
        let state = StatusItemState(model: model, time: 0)
        #expect(state.accessory != nil)
        #expect(state.layout.accessoryX == StatusItemLayout.padding + StatusItemLayout.tokenRingDiameter * 2 + StatusItemLayout.tokenRingGap)
        #expect(state.layout.secondaryX == state.layout.accessoryX + state.layout.accessoryWidth)
        model.subscriptionBalances = SubscriptionBalanceState(defaults: defaults, legacy: nil)
        model.subscriptionBalances.showsMenuBar = false
        let hidden = StatusItemState(model: model, time: 0)
        #expect(hidden.accessory == nil)
        #expect(state.layout.length - hidden.layout.length == state.layout.accessoryWidth)
    }

    @Test func builtInQuotaReplacesBalanceInTheSameSlotAndPersists() throws {
        _ = NSApplication.shared
        let suite = "MenuBarAccessory.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = AppSettings(defaults: defaults)
        let model = AppModel(settings: settings,
            updates: UpdateController(configuration: .current(environment: [:]), store: UpdateStore(defaults: defaults)))
        model.l10n.apply(.en)
        model.subscriptionBalances = SubscriptionBalanceState(defaults: defaults, legacy: nil)
        model.subscriptionBalances.showsMenuBar = true
        settings.liveUnit = .tokens

        let now = QuotaController.nowMs()
        var snapshot = SpeedSnapshot.empty
        snapshot.codexQuota = QuotaSnapshot(source: .codex, observedMs: now, windows: [
            .init(kind: .sevenDay, usedPercent: 31, resetsAtMs: now + 1_800_000),
            .init(kind: .fiveHour, usedPercent: 5, resetsAtMs: now + 1_800_000),
        ])
        model.store.publishLive(snapshot)

        let balance = StatusItemState(model: model, time: 0)
        #expect(balance.accessory == .balance(model.subscriptionBalances.menuBarTitle))
        settings.barAccessory = SourceKind.codex.rawValue
        let quota = StatusItemState(model: model, time: 0)
        #expect(quota.accessory == .quota(percent: 5))
        #expect(quota.accessory?.text == "5")
        #expect(quota.layout.accessoryX == balance.layout.accessoryX)
        #expect(quota.layout.tokenRings && model.subscriptionBalances.showsMenuBar)
        #expect(model.statusItemAccessory?.spoken.contains("5% used") == true)

        model.subscriptionBalances.showsMenuBar = false
        settings.barQuotaPeriod = .sevenDay
        let weekly = StatusItemState(model: model, time: 0)
        #expect(weekly.accessory == .quota(percent: 31))
        #expect(weekly.accessory?.text == "31")
        #expect(weekly.layout.accessoryWidth == quota.layout.accessoryWidth)
        let reloaded = AppSettings(defaults: defaults)
        #expect(reloaded.barAccessory == SourceKind.codex.rawValue)
        #expect(reloaded.barQuotaPeriod == .sevenDay)

        settings.quotaCodex = false
        let unavailable = StatusItemState(model: model, time: 0)
        #expect(unavailable.accessory == .quota(percent: nil))
        #expect(unavailable.accessory?.text == "—")
        settings.barAccessory = StatusItemAccessory.off
        #expect(StatusItemState(model: model, time: 0).accessory == nil)
        defaults.set(SourceKind.opencode.rawValue, forKey: "barAccessory")
        #expect(AppSettings(defaults: defaults).barAccessory == StatusItemAccessory.balances)
    }

    @Test(arguments: [2, 100])
    func quotaPercentageUsesTheSameCenteredRingAsSpeed(percent: Int) throws {
        _ = NSApplication.shared
        let suite = "MenuBarQuotaText.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = AppSettings(defaults: defaults)
        let model = AppModel(settings: settings,
            updates: UpdateController(configuration: .current(environment: [:]), store: UpdateStore(defaults: defaults)))
        model.l10n.apply(.zhHans)
        settings.liveUnit = .tokens
        settings.barMode = .glyphValue
        settings.barAccessory = SourceKind.codex.rawValue
        settings.barQuotaPeriod = .sevenDay
        settings.barSecondary = false
        settings.barTraffic = .off
        settings.barIntelligence = false

        let now = QuotaController.nowMs()
        let groupName = model.l10n("quota.window.credits")
        var snapshot = SpeedSnapshot.empty
        snapshot.codexQuota = QuotaSnapshot(source: .codex, observedMs: now, windows: [
            .init(kind: .sevenDay, name: groupName, usedPercent: Double(percent), resetsAtMs: now + 1_800_000),
        ])
        model.store.publishLive(snapshot)
        var state = StatusItemState(model: model, time: 0)
        let label = String(percent)
        #expect(state.accessory?.text == label)
        state.value = label
        state.ring = .init(fraction: Double(percent) / 100, fillOpacity: 1, glow: 0)
        let ringWidth = Int(StatusItemLayout.tokenRingDiameter * 2)
        let speedStart = Int(StatusItemLayout.padding * 2)
        let quotaStart = Int((state.layout.accessoryX + StatusItemLayout.tokenRingGap) * 2)
        #expect(quotaStart + ringWidth == Int(state.layout.secondaryX * 2))
        let size = NSSize(width: state.layout.length, height: state.layout.height)
        for dark in [false, true] {
            let bitmap = try #require(StatusItemArtist.render(state, dark: dark, size: size))
            let pixels = NSBitmapImageRep(cgImage: bitmap)
            let matchesSpeedRing = (0..<pixels.pixelsHigh).allSatisfy { y in
                (0..<ringWidth).allSatisfy { offset in
                    pixels.colorAt(x: speedStart + offset, y: y) == pixels.colorAt(x: quotaStart + offset, y: y)
                }
            }
            #expect(matchesSpeedRing)
            let midY = pixels.pixelsHigh / 2
            let hasCenteredInk = ((midY - 4)...(midY + 4)).contains { y in
                (quotaStart + 12..<quotaStart + ringWidth - 12).contains { x in
                    (pixels.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.5
                }
            }
            #expect(hasCenteredInk)
        }
    }

    @Test func allThreeDisplayChoicesControlBothRingsImmediately() throws {
        _ = NSApplication.shared
        let suite = "MenuBarModes.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = AppModel(settings: AppSettings(defaults: defaults),
            updates: UpdateController(configuration: .current(environment: [:]), store: UpdateStore(defaults: defaults)))
        model.subscriptionBalances = SubscriptionBalanceState(defaults: defaults, legacy: nil)
        model.subscriptionBalances.showsMenuBar = false
        model.settings.liveUnit = .tokens
        model.settings.barSecondary = false
        model.settings.barTraffic = .off
        model.settings.barIntelligence = false
        var snapshot = SpeedSnapshot.empty
        snapshot.intervalRates = MeasuredRateWindow(endedAtMs: 1000, sampleCount: 2, byAgent: ["a": Rate(output: 60), "b": Rate(output: 120)])
        model.store.publishLive(snapshot)
        var images: [Data] = []
        for mode in BarDisplayMode.allCases {
            model.settings.barMode = mode
            let state = StatusItemState(model: model, time: 0)
            #expect(state.layout.showsGlyph == mode.showsGlyph)
            #expect(state.layout.showsValue == mode.showsValue)
            #expect(state.value == "180" && state.averageValue == "90")
            #expect(state.layout.unit == nil && state.layout.ttft == nil)
            let bitmap = try #require(StatusItemArtist.render(state, dark: false,
                size: NSSize(width: state.layout.length, height: state.layout.height)))
            let png = try #require(NSBitmapImageRep(cgImage: bitmap).representation(using: .png, properties: [:]))
            images.append(png)
            try png.write(to: URL(fileURLWithPath: "/tmp/agentspeed-mode-\(mode.rawValue).png"))
        }
        #expect(Set(images).count == 3) // Each stored choice produces a distinct rendered result.
    }

}
