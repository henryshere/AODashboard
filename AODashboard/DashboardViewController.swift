import UIKit

final class DashboardViewController: UIViewController {

    private let settings = AppSettings.shared
    private let locationProvider = LocationProvider()
    private let outdoorSource = OpenMeteoSource()

    private let clockCard = UIView()
    private let clockHighlight = UIView()
    private let pageGradient = CAGradientLayer()
    private let clockView = ClockView()
    private let tilesStack = UIStackView()
    private var tileViews: [TileView] = []
    private let statusLabel = UILabel()

    private var palette: Palette = Theme.night
    private var currentMode: AppearanceMode = .night
    private var snapshot: EnvironmentSnapshot?
    private var lastSuccess: Date?

    private var clockTimer: Timer?
    private var dataTimer: Timer?

    private var portraitConstraints: [NSLayoutConstraint] = []
    private var landscapeConstraints: [NSLayoutConstraint] = []
    private var isLandscape = false
    private var orientationLayoutApplied = false
    private var lastMinute = -1
    private var lastRefreshDay: Date?
    private var notificationsRegistered = false

    private var savedBrightness: CGFloat?
    private var brightnessApplied = false

    private let clockFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    override var prefersStatusBarHidden: Bool {
        return true
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .all
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        configureHierarchy()
        configureGestures()
        applyStoredSettings()
        updateClock()
        refreshData()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIApplication.shared.isIdleTimerDisabled = true
        registerNotifications()
        startTimers()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopTimers()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        stopTimers()
        restoreBrightness(clearSaved: true)
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func configureHierarchy() {
        pageGradient.startPoint = CGPoint(x: 0.5, y: 0)
        pageGradient.endPoint = CGPoint(x: 0.5, y: 1)
        view.layer.insertSublayer(pageGradient, at: 0)

        clockCard.translatesAutoresizingMaskIntoConstraints = false
        clockCard.backgroundColor = palette.card
        clockCard.layer.cornerRadius = 24
        clockCard.layer.borderWidth = 1
        clockCard.layer.borderColor = palette.cardBorder.cgColor
        clockCard.layer.shadowOffset = .zero
        clockCard.layer.masksToBounds = false
        clockCard.clipsToBounds = false
        view.addSubview(clockCard)

        clockHighlight.backgroundColor = palette.cardHighlight
        clockCard.addSubview(clockHighlight)

        clockView.translatesAutoresizingMaskIntoConstraints = false
        clockCard.addSubview(clockView)

        tilesStack.translatesAutoresizingMaskIntoConstraints = false
        tilesStack.axis = .horizontal
        tilesStack.distribution = .fillEqually
        tilesStack.alignment = .fill
        tilesStack.spacing = 12
        view.addSubview(tilesStack)

        for index in 0..<4 {
            let tile = TileView()
            tile.tag = index
            tileViews.append(tile)
            tilesStack.addArrangedSubview(tile)
        }

        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.font = UIFont.systemFont(ofSize: 10, weight: .regular)
        statusLabel.textAlignment = .center
        statusLabel.textColor = palette.unit
        statusLabel.isHidden = true
        view.addSubview(statusLabel)

        NSLayoutConstraint.activate([
            clockView.leadingAnchor.constraint(equalTo: clockCard.leadingAnchor),
            clockView.trailingAnchor.constraint(equalTo: clockCard.trailingAnchor),
            clockView.topAnchor.constraint(equalTo: clockCard.topAnchor),
            clockView.bottomAnchor.constraint(equalTo: clockCard.bottomAnchor),

            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            statusLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 16),
            statusLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -16),
            statusLabel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -2)
        ])

        let cardLeading = clockCard.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16)
        let cardTop = clockCard.topAnchor.constraint(equalTo: view.topAnchor, constant: 16)

        portraitConstraints = [
            cardLeading,
            cardTop,
            clockCard.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            clockCard.bottomAnchor.constraint(equalTo: tilesStack.topAnchor, constant: -16),
            tilesStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            tilesStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            tilesStack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -16),
            tilesStack.heightAnchor.constraint(equalToConstant: 175)
        ]

        landscapeConstraints = [
            cardLeading,
            cardTop,
            clockCard.trailingAnchor.constraint(equalTo: tilesStack.leadingAnchor, constant: -16),
            clockCard.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -16),
            tilesStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            tilesStack.widthAnchor.constraint(equalToConstant: 175),
            tilesStack.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
            tilesStack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -16)
        ]
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        let landscape = view.bounds.width > view.bounds.height
        guard !orientationLayoutApplied || landscape != isLandscape else { return }
        orientationLayoutApplied = true
        isLandscape = landscape
        applyOrientationLayout()
    }

    private func applyOrientationLayout() {
        NSLayoutConstraint.deactivate(portraitConstraints + landscapeConstraints)
        if isLandscape {
            tilesStack.axis = .vertical
            clockView.layout = .landscape
            NSLayoutConstraint.activate(landscapeConstraints)
        } else {
            tilesStack.axis = .horizontal
            clockView.layout = .portrait
            NSLayoutConstraint.activate(portraitConstraints)
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        pageGradient.frame = view.bounds
        clockCard.layer.shadowPath = UIBezierPath(roundedRect: clockCard.bounds, cornerRadius: 24).cgPath
        clockHighlight.frame = CGRect(x: 24, y: 1, width: clockCard.bounds.width - 48, height: 1)
    }

    private func configureGestures() {
        let clockPress = UILongPressGestureRecognizer(target: self, action: #selector(handleClockPress(_:)))
        clockPress.minimumPressDuration = 1.5
        clockCard.addGestureRecognizer(clockPress)

        for tile in tileViews {
            let tileTap = UITapGestureRecognizer(target: self, action: #selector(handleTileTap(_:)))
            tile.addGestureRecognizer(tileTap)
        }
    }

    @objc private func handleTileTap(_ gesture: UITapGestureRecognizer) {
        guard let index = gesture.view?.tag, index >= 0, index < tileViews.count else { return }
        let keys = settings.tileKeys
        let current = keys[index]
        guard let counterpart = current.counterpart else { return }
        guard !keys.contains(counterpart) else { return }

        var updated = keys
        updated[index] = counterpart
        settings.tileKeys = updated

        let tile = tileViews[index]
        let snapshot = self.snapshot
        let palette = self.palette
        UIView.transition(with: tile, duration: 0.4, options: [.transitionFlipFromLeft, .allowAnimatedContent], animations: {
            tile.configure(key: counterpart, snapshot: snapshot, palette: palette)
        }, completion: nil)
        updateStatus(snapshot ?? offlineSnapshot())
    }

    @objc private func handleClockPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        openSettings()
    }

    private func applyStoredSettings() {
        currentMode = effectiveAppearanceMode()
        palette = Theme.palette(for: currentMode)
        applyPalette()
        reloadTiles()
        applyBrightness()
    }

    private func applyPalette() {
        pageGradient.colors = [palette.pageTop.cgColor, palette.page.cgColor]
        clockCard.backgroundColor = palette.card
        clockCard.layer.borderColor = palette.cardBorder.cgColor
        clockCard.layer.shadowColor = palette.cardShadow.cgColor
        clockCard.layer.shadowOpacity = 1
        clockCard.layer.shadowRadius = palette.isDay ? 16 : 24
        clockCard.layer.shadowOffset = CGSize(width: 0, height: palette.isDay ? 12 : 18)
        clockView.apply(palette)
        statusLabel.textColor = palette.unit
        for tile in tileViews {
            tile.apply(palette)
        }
    }

    private func reloadTiles() {
        let keys = settings.tileKeys
        for (index, tile) in tileViews.enumerated() {
            tile.configure(key: keys[index], snapshot: snapshot, palette: palette)
        }
    }

    // MARK: - Data

    private func refreshData() {
        locationProvider.request { [weak self] result in
            guard let self = self else { return }
            // Fresh fix first, then the last cached coordinate, then the device time zone.
            let location = result ?? self.locationProvider.cached ?? LocationProvider.timezoneFallback()
            guard let location = location else {
                self.apply(snapshot: self.offlineSnapshot())
                return
            }
            self.outdoorSource.fetch(latitude: location.latitude, longitude: location.longitude) { [weak self] reading in
                guard let self = self else { return }
                guard let reading = reading else {
                    self.apply(snapshot: self.offlineSnapshot())
                    return
                }
                self.apply(snapshot: self.makeSnapshot(reading: reading, city: location.city))
            }
        }
    }

    private func offlineSnapshot() -> EnvironmentSnapshot {
        return EnvironmentSnapshot.offline(
            city: settings.lastCity,
            sunrise: settings.lastSunrise,
            sunset: settings.lastSunset
        )
    }

    private func makeSnapshot(reading: OutdoorReading, city: String?) -> EnvironmentSnapshot {
        if let sunrise = reading.sunrise { settings.lastSunrise = sunrise }
        if let sunset = reading.sunset { settings.lastSunset = sunset }
        return EnvironmentSnapshot(
            values: reading.values,
            timestamp: Date(),
            indoorOnline: false,
            outdoorOnline: true,
            outdoorTempHigh: reading.tempHigh,
            outdoorTempLow: reading.tempLow,
            windDirection: reading.windDirection,
            windScale: reading.windScale,
            uvIndex: reading.uvIndex,
            city: city,
            sunrise: reading.sunrise ?? settings.lastSunrise,
            sunset: reading.sunset ?? settings.lastSunset
        )
    }

    private func apply(snapshot: EnvironmentSnapshot) {
        self.snapshot = snapshot
        if snapshot.outdoorOnline {
            lastSuccess = snapshot.timestamp
        }
        reloadTiles()
        updateStatus(snapshot)
        updateAppearanceIfNeeded()
    }

    // The status line only speaks for sources that are actually on screen, so an indoor tile that
    // is never displayed cannot make the whole dashboard look broken.
    private func updateStatus(_ snapshot: EnvironmentSnapshot) {
        let failed = settings.tileKeys.filter { !snapshot.isOnline(for: $0) }
        guard !failed.isEmpty else {
            statusLabel.isHidden = true
            statusLabel.text = nil
            return
        }
        let names = Set(failed.map { $0.isOutdoor ? "室外" : "室内" }).sorted().joined(separator: "、")
        let suffix = lastSuccess.map { " · 上次更新 \(clockFormatter.string(from: $0))" } ?? ""
        statusLabel.text = "\(names)数据离线\(suffix)"
        statusLabel.isHidden = false
    }

    private func updateClock() {
        let now = Date()
        clockView.update(date: now)
        clockView.accessibilityLabel = "时间 \(clockView.clockAccessibilityText)"

        let minute = Calendar.current.component(.minute, from: now)
        if minute != lastMinute {
            lastMinute = minute
            updateAppearanceIfNeeded()
            applyBrightness()
        }

        // Past midnight the cached sunrise/sunset belongs to yesterday, so the appearance would fall
        // back to the 06:00/18:00 band until the next poll. Fetch the new day's pair right away.
        if let previous = lastRefreshDay {
            if !Calendar.current.isDate(previous, inSameDayAs: now) {
                refreshData()
            }
        }
        lastRefreshDay = now
    }

    private func effectiveAppearanceMode() -> AppearanceMode {
        return Theme.effectiveMode(
            for: settings.appearanceMode,
            sunrise: snapshot?.sunrise ?? settings.lastSunrise,
            sunset: snapshot?.sunset ?? settings.lastSunset
        )
    }

    private func updateAppearanceIfNeeded() {
        let mode = effectiveAppearanceMode()
        guard mode != currentMode else { return }
        currentMode = mode
        palette = Theme.palette(for: mode)
        UIView.transition(with: view, duration: 0.3, options: [.transitionCrossDissolve, .allowAnimatedContent], animations: {
            self.applyPalette()
            self.reloadTiles()
        }, completion: nil)
    }

    private func startTimers() {
        if clockTimer == nil {
            let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
                self?.updateClock()
            }
            RunLoop.main.add(timer, forMode: .common)
            clockTimer = timer
        }
        if dataTimer == nil {
            // Open-Meteo updates current conditions every 15 minutes and air quality hourly, so a
            // 10 minute poll is already finer than the upstream data.
            let timer = Timer(timeInterval: 600.0, repeats: true) { [weak self] _ in
                self?.refreshData()
            }
            RunLoop.main.add(timer, forMode: .common)
            dataTimer = timer
        }
    }

    private func stopTimers() {
        clockTimer?.invalidate()
        clockTimer = nil
        dataTimer?.invalidate()
        dataTimer = nil
    }

    private func registerNotifications() {
        guard !notificationsRegistered else { return }
        notificationsRegistered = true
        NotificationCenter.default.addObserver(self, selector: #selector(appWillResignActive), name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(appDidBecomeActive), name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    @objc private func appWillResignActive() {
        if let saved = savedBrightness {
            UIScreen.main.brightness = saved
        }
    }

    @objc private func appDidBecomeActive() {
        updateClock()
        applyBrightness()
        refreshData()
    }

    private func applyBrightness() {
        switch settings.brightnessMode {
        case .auto:
            restoreBrightness(clearSaved: true)
        case .schedule:
            if savedBrightness == nil {
                savedBrightness = UIScreen.main.brightness
            }
            UIScreen.main.brightness = scheduledBrightness()
            brightnessApplied = true
        }
    }

    private func scheduledBrightness() -> CGFloat {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour >= 1 && hour < 6 {
            return 0.08
        }
        if hour >= 6 && hour < 9 {
            return 0.50
        }
        if hour >= 9 && hour < 16 {
            return 1.0
        }
        return 0.75
    }

    private func restoreBrightness(clearSaved: Bool) {
        if brightnessApplied, let saved = savedBrightness {
            UIScreen.main.brightness = saved
        }
        if clearSaved {
            savedBrightness = nil
        }
        brightnessApplied = false
    }

    private func openSettings() {
        let controller = SettingsViewController(palette: palette)
        controller.onSave = { [weak self] in
            guard let self = self else { return }
            self.applyStoredSettings()
            self.refreshData()
        }
        let navigation = UINavigationController(rootViewController: controller)
        navigation.modalPresentationStyle = .formSheet
        present(navigation, animated: true, completion: nil)
    }
}
