import UIKit

/// 一个方块位：环境方块与计时内容叠在一起，底色和光环由这一层持有，
/// 这样跨颜色切换可以做成「先渐隐旧色再渐显新色」，呼吸灯也能和 seconds badge 同相位。
final class TileSlotView: UIView {

    let envTile = TileView()
    let flipView = FlipView()

    private let ringLayer = CAShapeLayer()
    private let glowLayer = CALayer()
    private let flashLayer = CALayer()
    private var pressTimer: Timer?
    private var isPressed = false
    private var palette: Palette = Theme.night
    private var haloColor: UIColor = Theme.night.accent
    private var isBreathing = false
    private var breathingBeginTime: CFTimeInterval?

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        ringLayer.frame = bounds
        ringLayer.path = UIBezierPath(roundedRect: bounds.insetBy(dx: 0.75, dy: 0.75), cornerRadius: 22).cgPath
        glowLayer.frame = bounds
        glowLayer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: 22).cgPath
        flashLayer.frame = bounds
    }

    func apply(_ palette: Palette) {
        self.palette = palette
        glowLayer.backgroundColor = palette.tile.cgColor
        envTile.apply(palette)
        applyHalo()
        if isBreathing {
            startBreathing(beginTime: breathingBeginTime)
        }
    }

    /// 跨颜色切换：先渐隐旧色，再渐显新色。同色不重复动画。
    func setHalo(_ color: UIColor, animated: Bool) {
        guard color != haloColor else { return }
        guard animated else {
            haloColor = color
            applyHalo()
            return
        }
        UIView.animate(withDuration: 0.15, animations: {
            self.ringLayer.opacity = 0
            self.glowLayer.opacity = 0
        }, completion: { _ in
            self.haloColor = color
            self.applyHalo()
            UIView.animate(withDuration: 0.15, animations: {
                self.ringLayer.opacity = 1
                self.glowLayer.opacity = 1
            })
        })
    }

    /// 同色静态转呼吸灯不做渐变，直接加动画；beginTime 用来和 seconds badge 保持同相位。
    func setBreathing(_ enabled: Bool, beginTime: CFTimeInterval?) {
        isBreathing = enabled
        breathingBeginTime = beginTime
        if enabled {
            startBreathing(beginTime: beginTime)
        } else {
            glowLayer.removeAnimation(forKey: "breathe")
        }
    }

    /// 按下反馈：按住超过 0.3 秒才显示，短按（翻面）不受影响。
    func beginPress() {
        pressTimer?.invalidate()
        pressTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
            self?.setPressed(true)
        }
    }

    func endPress() {
        pressTimer?.invalidate()
        pressTimer = nil
        setPressed(false)
    }

    private func setPressed(_ pressed: Bool) {
        guard pressed != isPressed else { return }
        isPressed = pressed
        UIView.animate(withDuration: 0.15, animations: {
            self.transform = pressed ? CGAffineTransform(scaleX: 0.97, y: 0.97) : .identity
            self.applyHalo()
        })
    }

    /// 新数据落地的更新效果：整格轻微提亮再回落，约 0.6 秒。
    func playFlash() {
        let animation = CAKeyframeAnimation(keyPath: "opacity")
        animation.values = [0.0, 0.20, 0.20, 0.0]
        animation.keyTimes = [0.0, 0.33, 0.45, 1.0]
        animation.duration = 0.6
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        flashLayer.removeAnimation(forKey: "flash")
        flashLayer.add(animation, forKey: "flash")
    }

    /// 新数据落地的更新效果：光环脉冲一次，约 0.6 秒。
    func playPulse() {
        let base = Float(palette.isDay ? 0.30 : 0.38)
        let timing = CAMediaTimingFunction(name: .easeInEaseOut)

        let opacity = CABasicAnimation(keyPath: "shadowOpacity")
        opacity.fromValue = base
        opacity.toValue = min(base * 2.2, 1.0)
        opacity.duration = 0.3
        opacity.autoreverses = true
        opacity.timingFunction = timing

        let radius = CABasicAnimation(keyPath: "shadowRadius")
        radius.fromValue = 11.0
        radius.toValue = 20.0
        radius.duration = 0.3
        radius.autoreverses = true
        radius.timingFunction = timing

        glowLayer.removeAnimation(forKey: "pulseOpacity")
        glowLayer.removeAnimation(forKey: "pulseRadius")
        glowLayer.add(opacity, forKey: "pulseOpacity")
        glowLayer.add(radius, forKey: "pulseRadius")
    }

    private func applyHalo() {
        // 按住期间把光环提亮一档，松手恢复。
        let boost: CGFloat = isPressed ? 1.7 : 1.0
        ringLayer.strokeColor = haloColor.withAlphaComponent(min((palette.isDay ? 0.45 : 0.55) * boost, 1.0)).cgColor
        glowLayer.shadowColor = haloColor.cgColor
        glowLayer.shadowOpacity = Float(min((palette.isDay ? 0.30 : 0.38) * boost, 1.0))
    }

    private func startBreathing(beginTime: CFTimeInterval?) {
        let base = Float(palette.isDay ? 0.30 : 0.38)
        let animation = CABasicAnimation(keyPath: "shadowOpacity")
        animation.fromValue = base * 0.6
        animation.toValue = base
        animation.duration = 2.5
        animation.autoreverses = true
        animation.repeatCount = .infinity
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        if let beginTime = beginTime {
            animation.beginTime = beginTime
        }
        glowLayer.removeAnimation(forKey: "breathe")
        glowLayer.add(animation, forKey: "breathe")
    }

    private func configure() {
        backgroundColor = .clear
        layer.masksToBounds = false
        clipsToBounds = false

        // 底色与外发光放在内容下面，光环放在内容上面：计时内容自带底色，会盖住下面的层。
        glowLayer.backgroundColor = palette.tile.cgColor
        glowLayer.cornerRadius = 22
        glowLayer.shadowOffset = .zero
        glowLayer.shadowRadius = 11
        layer.addSublayer(glowLayer)

        envTile.drawsSurface = false
        envTile.translatesAutoresizingMaskIntoConstraints = false
        flipView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(envTile)
        addSubview(flipView)

        ringLayer.fillColor = UIColor.clear.cgColor
        ringLayer.lineWidth = 1.5
        layer.addSublayer(ringLayer)

        // 闪白盖在内容上、光环下，平时完全透明。
        flashLayer.backgroundColor = UIColor.white.cgColor
        flashLayer.cornerRadius = 22
        flashLayer.opacity = 0
        layer.insertSublayer(flashLayer, below: ringLayer)

        NSLayoutConstraint.activate([
            envTile.leadingAnchor.constraint(equalTo: leadingAnchor),
            envTile.trailingAnchor.constraint(equalTo: trailingAnchor),
            envTile.topAnchor.constraint(equalTo: topAnchor),
            envTile.bottomAnchor.constraint(equalTo: bottomAnchor),

            flipView.leadingAnchor.constraint(equalTo: leadingAnchor),
            flipView.trailingAnchor.constraint(equalTo: trailingAnchor),
            flipView.topAnchor.constraint(equalTo: topAnchor),
            flipView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }
}

/// 只观察按下与抬起、从不参与识别，用来在长按的 1.2 秒里给方块做按下反馈。
final class PressObserverRecognizer: UIGestureRecognizer {

    var onPressChange: ((Bool) -> Void)?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        onPressChange?(true)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        onPressChange?(false)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        onPressChange?(false)
    }
}