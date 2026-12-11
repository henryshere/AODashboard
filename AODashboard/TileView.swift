import UIKit

final class TileView: UIView {

    private let dotView = UIView()
    private let titleLabel = UILabel()
    private let unitLabel = UILabel()
    private let valueLabel = UILabel()
    private let captionLabel = UILabel()

    private var palette: Palette = Theme.night
    private(set) var sensorKey: SensorKey = .indoorTemperature
    private var isFailed = false

    /// 宿主方块（TileSlotView）自己画底色和光环时，这里只负责内容。
    var drawsSurface = true

    /// 当前光环颜色，宿主方块据此统一绘制与切换。
    private(set) var haloColor: UIColor = TileView.indoorHalo

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(key: SensorKey, snapshot: EnvironmentSnapshot?, palette: Palette) {
        sensorKey = key
        // A tile whose source is offline shows the placeholder and the failure glow, never a value.
        // So does a tile whose source is online but has no reading for this key (for example when
        // the air-quality request failed while the forecast succeeded).
        let online = snapshot?.isOnline(for: key) ?? false
        let value = online ? snapshot?.values[key] : nil
        isFailed = value == nil
        titleLabel.text = key.title
        unitLabel.text = key.unit
        unitLabel.isHidden = key.unit.isEmpty
        valueLabel.text = key.formatted(value)
        let caption = isFailed ? nil : key.caption(snapshot)
        captionLabel.text = caption
        captionLabel.isHidden = caption == nil
        apply(palette)
        accessibilityLabel = isFailed ? "\(key.title) 无数据" : "\(key.title) \(key.formatted(value))\(key.unit)"
    }

    func apply(_ palette: Palette) {
        self.palette = palette

        let halo: UIColor
        if isFailed {
            halo = palette.failure
        } else {
            halo = sensorKey.isOutdoor ? TileView.outdoorHalo : TileView.indoorHalo
        }
        haloColor = halo

        if drawsSurface {
            backgroundColor = palette.tile
            layer.cornerRadius = 22
            layer.borderWidth = 1.5
            layer.borderColor = halo.withAlphaComponent(palette.isDay ? 0.45 : 0.55).cgColor
            layer.shadowColor = halo.cgColor
            layer.shadowOpacity = Float(palette.isDay ? 0.30 : 0.38)
            layer.shadowRadius = 11
            layer.shadowOffset = .zero
            layer.masksToBounds = false
        } else {
            // 宿主方块自己画底色和光环，这里必须完全透明，否则会盖住宿主的光环。
            backgroundColor = .clear
            layer.borderWidth = 0
            layer.shadowOpacity = 0
        }

        dotView.backgroundColor = halo
        dotView.layer.shadowColor = halo.cgColor
        dotView.layer.shadowOpacity = 0.9
        dotView.layer.shadowRadius = 4
        dotView.layer.shadowOffset = .zero

        titleLabel.textColor = palette.title
        unitLabel.textColor = palette.unit
        valueLabel.textColor = palette.numeral
        captionLabel.textColor = palette.unit
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: 22).cgPath
        dotView.layer.shadowPath = UIBezierPath(ovalIn: dotView.bounds).cgPath
    }

    private static let indoorHalo = UIColor(hex: 0x34D399)
    private static let outdoorHalo = UIColor(hex: 0x60A5FA)

    private func configure() {
        backgroundColor = palette.tile
        layer.cornerRadius = 22
        isAccessibilityElement = true
        clipsToBounds = false

        dotView.layer.cornerRadius = 3
        dotView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(dotView)

        titleLabel.font = UIFont.systemFont(ofSize: 13, weight: .medium)
        titleLabel.numberOfLines = 1
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.75

        unitLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        unitLabel.numberOfLines = 1
        unitLabel.textAlignment = .right

        valueLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 64, weight: .light)
        valueLabel.numberOfLines = 1
        valueLabel.textAlignment = .center
        valueLabel.adjustsFontSizeToFitWidth = true
        valueLabel.minimumScaleFactor = 0.6

        captionLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        captionLabel.numberOfLines = 1
        captionLabel.textAlignment = .center
        captionLabel.adjustsFontSizeToFitWidth = true
        captionLabel.minimumScaleFactor = 0.75

        for subview in [titleLabel, unitLabel, valueLabel, captionLabel] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            addSubview(subview)
        }

        NSLayoutConstraint.activate([
            dotView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),
            dotView.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            dotView.widthAnchor.constraint(equalToConstant: 6),
            dotView.heightAnchor.constraint(equalToConstant: 6),

            titleLabel.leadingAnchor.constraint(equalTo: dotView.trailingAnchor, constant: 7),
            titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: 18),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: unitLabel.leadingAnchor, constant: -4),

            unitLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -18),
            unitLabel.firstBaselineAnchor.constraint(equalTo: titleLabel.firstBaselineAnchor),

            valueLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            valueLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            valueLabel.centerYAnchor.constraint(equalTo: centerYAnchor),

            captionLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            captionLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            captionLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14)
        ])
    }
}
