import UIKit
import AudioToolbox

final class DashboardViewController: UIViewController {

    private let settings = AppSettings.shared
    private let locationProvider = LocationProvider()
    private let outdoorSource = OpenMeteoSource()

    private let clockCard = UIView()
    private let clockHighlight = UIView()
    private let pageGradient = CAGradientLayer()
    private let clockView = ClockView()
    private let tilesStack = UIStackView()
    private var slots: [TileSlotView] = []
    private var previewTiles: [TimerTileView] = []
    private var countdownTiles: [TimerTileView] = []
    private var colonLabels: [UILabel] = []
    private let statusLabel = UILabel()

    private var palette: Palette = Theme.night
    private var currentMode: AppearanceMode = .night
    private var snapshot: EnvironmentSnapshot?
    private var lastSuccess: Date?

    private var clockTimer: Timer?
    private var dataTimer: Timer?
    private var alarmTimer: Timer?

    private var portraitConstraints: [NSLayoutConstraint] = []
    private var landscapeConstraints: [NSLayoutConstraint] = []
    private var isLandscape = false
    private var orientationLayoutApplied = false
    private var lastMinute = -1
    private var lastRefreshDay: Date?
    private var notificationsRegistered = false
    private var didSyncTilesOnce = false
    private var isRefreshing = false

    private var savedBrightness: CGFloat?
    private var brightnessApplied = false

    // 计时模式：idle → preview(累加) → running(绝对结束时间) → finished → idle。
    private enum TimerMode {
        case idle
        case preview(total: TimeInterval)
        case running(end: Date, total: TimeInterval)
        case finished
    }
    private var timerMode: TimerMode = .idle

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
        stopAlarm()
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
            let slot = TileSlotView()
            slot.tag = index
            slots.append(slot)
            tilesStack.addArrangedSubview(slot)

            previewTiles.append(TimerTileView())
            countdownTiles.append(TimerTileView())
        }

        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.font = UIFont.systemFont(ofSize: 10, weight: .regular)
        statusLabel.textAlignment = .center
        statusLabel.textColor = palette.unit
        statusLabel.isHidden = true
        view.addSubview(statusLabel)

        // 倒计时的冒号压在时/分、分/秒两个交界上，0.3 秒渐显渐隐。
        for _ in 0..<2 {
            let colon = UILabel()
            colon.text = ":"
            colon.font = UIFont.monospacedDigitSystemFont(ofSize: 64, weight: .light)
            colon.textColor = palette.numeral
            colon.textAlignment = .center
            colon.alpha = 0
            colon.isUserInteractionEnabled = false
            view.addSubview(colon)
            colonLabels.append(colon)
        }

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
            tilesStack.leadingAnchor.constraint(equalTo: view.trailingAnchor, constant: -191),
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
        layoutColons()
    }

    private func configureGestures() {
        let clockPress = UILongPressGestureRecognizer(target: self, action: #selector(handleClockPress(_:)))
        clockPress.minimumPressDuration = 1.5
        clockCard.addGestureRecognizer(clockPress)

        // 徽章本身不接收触摸，所以在时钟卡上做命中判断。
        let badgeTap = UITapGestureRecognizer(target: self, action: #selector(handleBadgeTap(_:)))
        clockCard.addGestureRecognizer(badgeTap)

        for slot in slots {
            let slotTap = UITapGestureRecognizer(target: self, action: #selector(handleSlotTap(_:)))
            slot.addGestureRecognizer(slotTap)

            let slotPress = UILongPressGestureRecognizer(target: self, action: #selector(handleSlotLongPress(_:)))
            slotPress.minimumPressDuration = 1.2
            slot.addGestureRecognizer(slotPress)

            // 按下反馈要覆盖按住的这 1.2 秒，所以单独观察按下与抬起；短按不到 0.3 秒不显示。
            let observer = PressObserverRecognizer()
            observer.onPressChange = { [weak self, weak slot] pressed in
                guard let self = self, let slot = slot else { return }
                guard case .idle = self.timerMode else { return }
                if pressed {
                    slot.beginPress()
                } else {
                    slot.endPress()
                }
            }
            slot.addGestureRecognizer(observer)
        }
    }

    @objc private func handleBadgeTap(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: clockView)
        guard clockView.containsBadge(point) else { return }
        toggleTimerModeFromBadge()
    }

    private func toggleTimerModeFromBadge() {
        switch timerMode {
        case .idle:
            enterPreview()
        case .preview:
            exitTimerMode()
        case .running, .finished:
            // 倒计时期间以及倒计时结束但用户未取消时，单击徽章没有任何反应。
            break
        }
    }

    @objc private func handleSlotTap(_ gesture: UITapGestureRecognizer) {
        guard let index = gesture.view?.tag else { return }
        handleSlotTap(index: index)
    }

    private func handleSlotTap(index: Int) {
        switch timerMode {
        case .idle:
            flipEnvTile(at: index)
        case .preview:
            switch index {
            case 0: addDuration(10)
            case 1: addDuration(60)
            case 2: addDuration(900)
            case 3: startCountdown()
            default: break
            }
        case .running, .finished:
            guard index == 3 else { return }
            exitTimerMode()
        }
    }

    private func flipEnvTile(at index: Int) {
        guard index >= 0, index < slots.count else { return }
        let keys = settings.tileKeys
        let current = keys[index]
        guard let counterpart = current.counterpart else { return }
        guard !keys.contains(counterpart) else { return }

        var updated = keys
        updated[index] = counterpart
        settings.tileKeys = updated

        let slot = slots[index]
        let snapshot = self.snapshot
        let palette = self.palette
        UIView.transition(with: slot.envTile, duration: 0.4, options: [.transitionFlipFromLeft, .allowAnimatedContent], animations: {
            slot.envTile.configure(key: counterpart, snapshot: snapshot, palette: palette)
        }, completion: nil)
        slot.setHalo(slot.envTile.haloColor, animated: true)
        updateStatus(snapshot ?? offlineSnapshot())
    }

    @objc private func handleSlotLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard let slot = gesture.view as? TileSlotView else { return }
        switch gesture.state {
        case .began:
            // timer mode 下方块是计时控件，长按忽略；刷新在飞时再长按也忽略。
            guard case .idle = timerMode else { return }
            guard !isRefreshing, !locationProvider.isBusy else { return }
            isRefreshing = true
            refreshData { [weak self] _ in
                guard let self = self else { return }
                self.isRefreshing = false
                guard case .idle = self.timerMode else { return }
                // 四格一起播：前两格闪白，后两格光环脉冲。
                for (index, slot) in self.slots.enumerated() {
                    if index < 2 {
                        slot.playFlash()
                    } else {
                        slot.playPulse()
                    }
                }
            }
        case .ended, .cancelled, .failed:
            slot.endPress()
        default:
            break
        }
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
        for slot in slots {
            slot.apply(palette)
        }
        for tile in previewTiles + countdownTiles {
            tile.apply(palette)
        }
        for colon in colonLabels {
            colon.textColor = palette.numeral
        }
    }

    private func reloadTiles() {
        let keys = settings.tileKeys
        let animated = didSyncTilesOnce
        didSyncTilesOnce = true
        for (index, slot) in slots.enumerated() {
            slot.envTile.configure(key: keys[index], snapshot: snapshot, palette: palette)
            if case .idle = timerMode {
                slot.setHalo(slot.envTile.haloColor, animated: animated)
            }
        }
    }

    // MARK: - Data

    /// 刷新所有数据源；completion 在新值落地（或失败态落地）之后调用，参数表示是否取到了读数。
    private func refreshData(completion: ((Bool) -> Void)? = nil) {
        locationProvider.request { [weak self] result in
            guard let self = self else { return }
            // Fresh fix first, then the last cached coordinate, then the device time zone.
            let location = result ?? self.locationProvider.cached ?? LocationProvider.timezoneFallback()
            guard let location = location else {
                self.apply(snapshot: self.offlineSnapshot())
                completion?(false)
                return
            }
            self.outdoorSource.fetch(latitude: location.latitude, longitude: location.longitude) { [weak self] reading in
                guard let self = self else { return }
                guard let reading = reading else {
                    self.apply(snapshot: self.offlineSnapshot())
                    completion?(false)
                    return
                }
                self.apply(snapshot: self.makeSnapshot(reading: reading, city: location.city))
                completion?(true)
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
    // is never displayed cannot make the whole dashboard look broken. In timer mode no environment
    // tile is on screen at all, so the line stays hidden.
    private func updateStatus(_ snapshot: EnvironmentSnapshot) {
        guard case .idle = timerMode else {
            statusLabel.isHidden = true
            statusLabel.text = nil
            return
        }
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
        updateTimer()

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

    // MARK: - Timer mode

    private func enterPreview() {
        timerMode = .preview(total: 0)
        let contents: [TimerTileView.Content] = [
            .option("+10 秒"),
            .option("+1 分钟"),
            .option("+15 分钟"),
            .play
        ]
        for (index, slot) in slots.enumerated() {
            let content = previewTiles[index]
            content.configure(contents[index], palette: palette)
            slot.setBreathing(false, beginTime: nil)
            slot.flipView.setContent(content, animated: true, baseline: slot.envTile)
            slot.setHalo(Theme.timerOrange, animated: true)
        }
        clockView.showPreview(hours: 0, minutes: 0, seconds: 0)
        clockView.setTimerTint(Theme.timerOrange, animated: true)
        clockView.setBreathing(false, animated: true)
        statusLabel.isHidden = true
        statusLabel.text = nil
    }

    private func exitTimerMode() {
        timerMode = .idle
        stopAlarm()
        setColons(visible: false)
        for slot in slots {
            slot.setBreathing(false, beginTime: nil)
            slot.flipView.setContent(nil, animated: true)
            slot.setHalo(slot.envTile.haloColor, animated: true)
        }
        clockView.clearPreview()
        clockView.setTimerTint(nil, animated: true)
        clockView.setBreathing(true, animated: false)
        updateStatus(snapshot ?? offlineSnapshot())
    }

    private func addDuration(_ seconds: TimeInterval) {
        guard case .preview(let total) = timerMode else { return }
        let updated = min(total + seconds, 359_999)
        timerMode = .preview(total: updated)
        let value = Int(updated)
        clockView.showPreview(hours: value / 3600, minutes: (value % 3600) / 60, seconds: value % 60)
    }

    private func startCountdown() {
        guard case .preview(let total) = timerMode, total > 0 else { return }
        timerMode = .running(end: Date().addingTimeInterval(total), total: total)

        // 呼吸灯与 seconds badge 共用同一个起始时刻，tile halo 的进度才能和 badge 一致。
        let begin = CACurrentMediaTime()
        clockView.clearPreview()
        clockView.setTimerTint(nil, animated: true)
        clockView.setBreathing(true, animated: false)
        clockView.startBreathing(beginTime: begin)

        let contents: [TimerTileView.Content] = [.digit("00"), .digit("00"), .digit("00"), .stop]
        for (index, slot) in slots.enumerated() {
            let content = countdownTiles[index]
            content.configure(contents[index], palette: palette)
            slot.flipView.setContent(content, animated: true)
            slot.setHalo(Theme.timerOrange, animated: true)
            slot.setBreathing(true, beginTime: begin)
        }
        setColons(visible: true)
        updateCountdownDigits()
    }

    private func updateTimer() {
        guard case .running(let end, _) = timerMode else { return }
        if end.timeIntervalSinceNow <= 0 {
            finishCountdown()
        } else {
            updateCountdownDigits()
        }
    }

    private func updateCountdownDigits() {
        let remaining: Int
        switch timerMode {
        case .running(let end, _):
            remaining = max(0, Int(ceil(end.timeIntervalSinceNow)))
        case .finished:
            remaining = 0
        default:
            return
        }
        countdownTiles[0].setDigit(String(format: "%02d", remaining / 3600))
        countdownTiles[1].setDigit(String(format: "%02d", (remaining % 3600) / 60))
        countdownTiles[2].setDigit(String(format: "%02d", remaining % 60))
    }

    private func finishCountdown() {
        timerMode = .finished
        updateCountdownDigits()
        startAlarm()
    }

    private func startAlarm() {
        stopAlarm()
        playAlertSound()
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.playAlertSound()
        }
        RunLoop.main.add(timer, forMode: .common)
        alarmTimer = timer
    }

    private func playAlertSound() {
        AudioServicesPlayAlertSound(1005)
    }

    private func stopAlarm() {
        alarmTimer?.invalidate()
        alarmTimer = nil
    }

    private func setColons(visible: Bool) {
        UIView.animate(withDuration: 0.3) {
            for label in self.colonLabels {
                label.alpha = visible ? 1 : 0
            }
        }
    }

    private func layoutColons() {
        guard slots.count == 4, colonLabels.count == 2 else { return }
        for index in 0..<2 {
            let left = slots[index].convert(slots[index].bounds, to: view)
            let right = slots[index + 1].convert(slots[index + 1].bounds, to: view)
            let label = colonLabels[index]
            label.sizeToFit()
            label.center = CGPoint(x: (left.maxX + right.minX) / 2.0, y: (left.midY + right.midY) / 2.0)
        }
    }

    // MARK: - Timers and lifecycle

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
