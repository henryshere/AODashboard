import UIKit

/// 计时模式下方块的内容：加时选项、倒计时数字、control 按钮。没有 title，也没有 caption。
final class TimerTileView: UIView {

    enum Content {
        case option(String)
        case digit(String)
        case play
        case stop
    }

    /// 方块位的圆角。内容层的底色必须用同一个圆角，否则方角会从圆角外面露出来。
    private static let cornerRadius: CGFloat = 22
    private static let symbolSize: CGFloat = 92

    private let valueLabel = UILabel()
    private let symbolView = UIView()
    private var palette: Palette = Theme.night
    private var content: Content = .digit("00")

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(_ content: Content, palette: Palette) {
        self.content = content
        self.palette = palette
        applyContent()
    }

    func apply(_ palette: Palette) {
        self.palette = palette
        applyContent()
    }

    /// 倒计时数字每秒直接改字，不走翻页。
    func setDigit(_ text: String) {
        guard case .digit = content else { return }
        valueLabel.text = text
    }

    private func applyContent() {
        symbolView.layer.sublayers?.forEach { $0.removeFromSuperlayer() }
        backgroundColor = palette.tile
        switch content {
        case .option(let text):
            valueLabel.isHidden = false
            symbolView.isHidden = true
            valueLabel.font = UIFont.systemFont(ofSize: 32, weight: .medium)
            valueLabel.textColor = palette.numeral
            valueLabel.text = text
        case .digit(let text):
            valueLabel.isHidden = false
            symbolView.isHidden = true
            valueLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 64, weight: .light)
            valueLabel.textColor = palette.numeral
            valueLabel.text = text
        case .play:
            valueLabel.isHidden = true
            symbolView.isHidden = false
            let color = palette.isDay ? Theme.timerPlayGreenDay : Theme.timerPlayGreen
            addDisc(color)
            addTriangle(color)
        case .stop:
            valueLabel.isHidden = true
            symbolView.isHidden = false
            let color = palette.isDay ? Theme.timerStopRedDay : Theme.timerStopRed
            addDisc(color)
            addSquare(color)
        }
    }

    /// control 按钮的底盘：同色淡填充加一圈细边，和数字方块保持同一套表面。
    private func addDisc(_ color: UIColor) {
        let inset: CGFloat = 3
        let disc = CAShapeLayer()
        disc.path = UIBezierPath(ovalIn: CGRect(x: inset, y: inset,
                                               width: TimerTileView.symbolSize - inset * 2,
                                               height: TimerTileView.symbolSize - inset * 2)).cgPath
        disc.fillColor = color.withAlphaComponent(0.16).cgColor
        disc.strokeColor = color.withAlphaComponent(0.40).cgColor
        disc.lineWidth = 1.5
        symbolView.layer.addSublayer(disc)
    }

    /// 圆角三角：三角形的重心落在中心，视觉上才不会偏左。
    private func addTriangle(_ color: UIColor) {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: 39, y: 32))
        path.addLine(to: CGPoint(x: 39, y: 60))
        path.addLine(to: CGPoint(x: 61, y: 46))
        path.close()
        let shape = CAShapeLayer()
        shape.path = path.cgPath
        shape.fillColor = color.cgColor
        shape.strokeColor = color.cgColor
        shape.lineWidth = 6
        shape.lineJoin = .round
        symbolView.layer.addSublayer(shape)
    }

    private func addSquare(_ color: UIColor) {
        let side: CGFloat = 30
        let origin = (TimerTileView.symbolSize - side) / 2
        let shape = CAShapeLayer()
        shape.path = UIBezierPath(roundedRect: CGRect(x: origin, y: origin, width: side, height: side),
                                  cornerRadius: 6).cgPath
        shape.fillColor = color.cgColor
        symbolView.layer.addSublayer(shape)
    }

    private func configure() {
        isUserInteractionEnabled = false
        layer.cornerRadius = TimerTileView.cornerRadius
        layer.masksToBounds = true

        valueLabel.textAlignment = .center
        valueLabel.adjustsFontSizeToFitWidth = true
        valueLabel.minimumScaleFactor = 0.6
        valueLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(valueLabel)

        symbolView.translatesAutoresizingMaskIntoConstraints = false
        symbolView.isUserInteractionEnabled = false
        addSubview(symbolView)

        NSLayoutConstraint.activate([
            valueLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            valueLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            valueLabel.centerYAnchor.constraint(equalTo: centerYAnchor),

            symbolView.centerXAnchor.constraint(equalTo: centerXAnchor),
            symbolView.centerYAnchor.constraint(equalTo: centerYAnchor),
            symbolView.widthAnchor.constraint(equalToConstant: TimerTileView.symbolSize),
            symbolView.heightAnchor.constraint(equalToConstant: TimerTileView.symbolSize)
        ])

        applyContent()
    }
}
