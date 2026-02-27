import AppKit
import ServiceManagement

enum RefreshInterval: Double, CaseIterable {
    case fifteenSeconds = 15
    case thirtySeconds = 30
    case oneMinute = 60
    case fiveMinutes = 300

    static let storageKey = "refreshIntervalSeconds"

    static func load(from defaults: UserDefaults = .standard) -> RefreshInterval {
        guard let storedValue = defaults.object(forKey: storageKey) as? NSNumber else {
            return .thirtySeconds
        }

        return RefreshInterval(rawValue: storedValue.doubleValue) ?? .thirtySeconds
    }

    init?(tag: Int) {
        self.init(rawValue: Double(tag))
    }

    var seconds: TimeInterval {
        rawValue
    }

    var menuTitle: String {
        switch self {
        case .fifteenSeconds:
            return "15 seconds"
        case .thirtySeconds:
            return "30 seconds"
        case .oneMinute:
            return "1 minute"
        case .fiveMinutes:
            return "5 minutes"
        }
    }

    func persist(to defaults: UserDefaults = .standard) {
        defaults.set(rawValue, forKey: Self.storageKey)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let priceStore = PriceStore()
    private let numberFormatter = NumberFormatter()
    private let timeFormatter = DateFormatter()

    private var currentRefreshInterval = RefreshInterval.load()
    private var statusItem: NSStatusItem?
    private var refreshTimer: Timer?
    private var latestSnapshot: QuoteSnapshot?
    private var refreshIntervalMenuItems: [RefreshInterval: NSMenuItem] = [:]

    private let bitcoinLabelItem = NSMenuItem(title: "Bitcoin", action: nil, keyEquivalent: "")
    private let bitcoinValueItem = NSMenuItem(title: "Loading...", action: nil, keyEquivalent: "")
    private let ethereumLabelItem = NSMenuItem(title: "Ethereum", action: nil, keyEquivalent: "")
    private let ethereumValueItem = NSMenuItem(title: "Loading...", action: nil, keyEquivalent: "")
    private let updatedAtItem = NSMenuItem(title: "Updated --", action: nil, keyEquivalent: "")
    private let refreshNowItem = NSMenuItem(title: "Refresh Now", action: #selector(refreshNow), keyEquivalent: "")
    private let refreshIntervalItem = NSMenuItem(title: "Refresh Interval", action: nil, keyEquivalent: "")
    private let launchAtLoginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
    private let quitItem = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q")

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureFormatters()
        configureStatusItem()
        configureMenu()
        updateStatusTitle(bitcoinUSD: nil, ethereumUSD: nil)
        updateLoginItemState()
        fetchLatestPrices()
        startRefreshTimer()
    }

    func applicationWillTerminate(_ notification: Notification) {
        refreshTimer?.invalidate()
    }

    private func configureFormatters() {
        numberFormatter.numberStyle = .currency
        numberFormatter.currencyCode = "USD"
        numberFormatter.maximumFractionDigits = 2
        numberFormatter.minimumFractionDigits = 2

        timeFormatter.timeStyle = .short
        timeFormatter.dateStyle = .none
    }

    private func configureStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.toolTip = "Bitcoin and Ethereum spot prices"
        statusItem = item
    }

    private func configureMenu() {
        let menu = NSMenu()

        bitcoinLabelItem.isEnabled = false
        bitcoinValueItem.isEnabled = false
        ethereumLabelItem.isEnabled = false
        ethereumValueItem.isEnabled = false
        updatedAtItem.isEnabled = false
        refreshNowItem.target = self
        launchAtLoginItem.target = self
        quitItem.target = self
        configureRefreshIntervalMenu()

        menu.addItem(bitcoinLabelItem)
        menu.addItem(bitcoinValueItem)
        menu.addItem(.separator())
        menu.addItem(ethereumLabelItem)
        menu.addItem(ethereumValueItem)
        menu.addItem(.separator())
        menu.addItem(updatedAtItem)
        menu.addItem(.separator())
        menu.addItem(refreshNowItem)
        menu.addItem(refreshIntervalItem)
        menu.addItem(launchAtLoginItem)
        menu.addItem(.separator())
        menu.addItem(quitItem)

        statusItem?.menu = menu
    }

    private func startRefreshTimer() {
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(
            timeInterval: currentRefreshInterval.seconds,
            target: self,
            selector: #selector(refreshNow),
            userInfo: nil,
            repeats: true
        )
    }

    private func configureRefreshIntervalMenu() {
        let menu = NSMenu()
        refreshIntervalMenuItems = [:]

        for interval in RefreshInterval.allCases {
            let item = NSMenuItem(title: interval.menuTitle, action: #selector(selectRefreshInterval(_:)), keyEquivalent: "")
            item.target = self
            item.tag = Int(interval.seconds)
            menu.addItem(item)
            refreshIntervalMenuItems[interval] = item
        }

        refreshIntervalItem.submenu = menu
        updateRefreshIntervalMenuState()
    }

    private func fetchLatestPrices() {
        priceStore.refresh { [weak self] result in
            DispatchQueue.main.async {
                self?.handle(result)
            }
        }
    }

    private func handle(_ result: Result<QuoteSnapshot, Error>) {
        switch result {
        case let .success(snapshot):
            latestSnapshot = snapshot
            bitcoinValueItem.title = formattedCurrency(snapshot.bitcoinUSD)
            ethereumValueItem.title = formattedCurrency(snapshot.ethereumUSD)
            updatedAtItem.title = "Updated \(timeFormatter.string(from: snapshot.updatedAt))"
            updateStatusTitle(bitcoinUSD: snapshot.bitcoinUSD, ethereumUSD: snapshot.ethereumUSD)
        case let .failure(error):
            if latestSnapshot == nil {
                bitcoinValueItem.title = "Unavailable"
                ethereumValueItem.title = "Unavailable"
                updateStatusTitle(bitcoinUSD: nil, ethereumUSD: nil)
            }

            updatedAtItem.title = "Update failed: \(error.localizedDescription)"
        }
    }

    private func updateStatusTitle(bitcoinUSD: Double?, ethereumUSD: Double?) {
        let title = QuoteFormatter.statusTitle(bitcoinUSD: bitcoinUSD, ethereumUSD: ethereumUSD)

        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        ]

        statusItem?.button?.attributedTitle = NSAttributedString(string: title, attributes: attributes)
    }

    private func formattedCurrency(_ value: Double) -> String {
        let number = NSNumber(value: value)
        return numberFormatter.string(from: number) ?? "$\(value)"
    }

    private func updateLoginItemState() {
        if #available(macOS 13.0, *) {
            launchAtLoginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        } else {
            launchAtLoginItem.isEnabled = false
            launchAtLoginItem.state = .off
            launchAtLoginItem.title = "Launch at Login (macOS 13+)"
        }
    }

    private func updateRefreshIntervalMenuState() {
        refreshIntervalItem.title = "Refresh Interval (\(currentRefreshInterval.menuTitle))"

        for interval in RefreshInterval.allCases {
            refreshIntervalMenuItems[interval]?.state = interval == currentRefreshInterval ? .on : .off
        }
    }

    @objc
    private func refreshNow() {
        updatedAtItem.title = "Updating..."
        fetchLatestPrices()
    }

    @objc
    private func selectRefreshInterval(_ sender: NSMenuItem) {
        guard let interval = RefreshInterval(tag: sender.tag) else {
            return
        }

        currentRefreshInterval = interval
        currentRefreshInterval.persist()
        updateRefreshIntervalMenuState()
        startRefreshTimer()
    }

    @objc
    private func toggleLaunchAtLogin() {
        guard #available(macOS 13.0, *) else {
            return
        }

        do {
            let service = SMAppService.mainApp

            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }

            updateLoginItemState()
        } catch {
            launchAtLoginItem.state = .off
            updatedAtItem.title = "Login item error: \(error.localizedDescription)"
        }
    }

    @objc
    private func quit() {
        NSApplication.shared.terminate(nil)
    }
}
