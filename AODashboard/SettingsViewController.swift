import UIKit

final class SettingsViewController: UIViewController {

    private let palette: Palette
    private let settings = AppSettings.shared

    private let appearanceControl = UISegmentedControl(items: ["自动", "日间", "夜间"])
    private let brightnessControl = UISegmentedControl(items: ["自动", "时间表"])

    var onSave: (() -> Void)?

    init(palette: Palette) {
        self.palette = palette
        super.init(nibName: nil, bundle: nil)
        preferredContentSize = CGSize(width: 560, height: 640)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = palette.page
        title = "设置"
        navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancel))
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .save, target: self, action: #selector(save))
        buildContent()
        styleNavigationBar()
    }

    @objc private func cancel() {
        dismiss(animated: true, completion: nil)
    }

    @objc private func save() {
        switch appearanceControl.selectedSegmentIndex {
        case 1: settings.appearanceMode = .day
        case 2: settings.appearanceMode = .night
        default: settings.appearanceMode = .auto
        }

        switch brightnessControl.selectedSegmentIndex {
        case 1: settings.brightnessMode = .schedule
        default: settings.brightnessMode = .auto
        }

        onSave?()
        dismiss(animated: true, completion: nil)
    }

    private func buildContent() {
        let scrollView = UIScrollView()
        scrollView.alwaysBounceVertical = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 18
        stack.isLayoutMarginsRelativeArrangement = true
        stack.layoutMargins = UIEdgeInsets(top: 18, left: 18, bottom: 24, right: 18)
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor)
        ])

        styleSegmented(appearanceControl)
        styleSegmented(brightnessControl)
        appearanceControl.selectedSegmentIndex = indexForAppearance(settings.appearanceMode)
        brightnessControl.selectedSegmentIndex = settings.brightnessMode == .schedule ? 1 : 0

        stack.addArrangedSubview(sectionTitle("外观"))
        stack.addArrangedSubview(card([
            appearanceControl,
            note("自动：按当前位置的日出日落切换；定位不可用时 06:00–18:00 为日间，其余为夜间。")
        ]))

        stack.addArrangedSubview(sectionTitle("亮度"))
        stack.addArrangedSubview(card([
            brightnessControl,
            note("时间表：01:00–06:00 8%　06:00–09:00 50%　09:00–16:00 100%　16:00–01:00 75%。最低 8%。"),
            note("使用时间表时，请在 iPad 设置中关闭自动亮度；应用无法读取或切换该开关。时间表编辑将在下一版提供。")
        ]))

        stack.addArrangedSubview(sectionTitle("数据"))
        stack.addArrangedSubview(card([
            note("室外：Open-Meteo，按 GPS 定位每 10 分钟刷新。"),
            note("室内：Mac 数据桥（米家 / Homebridge）尚未接入，室内方块显示 -- 。"),
            note("首次启动会请求定位权限，请选择「允许」。")
        ]))

        stack.addArrangedSubview(sectionTitle("方块"))
        let resetButton = UIButton(type: .system)
        resetButton.setTitle("恢复默认方块", for: .normal)
        resetButton.setTitleColor(palette.accent, for: .normal)
        resetButton.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        resetButton.contentHorizontalAlignment = .left
        resetButton.addTarget(self, action: #selector(resetTiles), for: .touchUpInside)
        stack.addArrangedSubview(card([
            resetButton,
            note("短按方块可切换对应项：温度、湿度、PM2.5 在室内与室外之间切换，室内CO₂ 与室外气压互相切换。同一内容不能重复使用。")
        ]))

        stack.addArrangedSubview(sectionTitle("关于"))
        stack.addArrangedSubview(card([
            note("AODashboard 0.10"),
            note("天气数据：Open-Meteo.com。定位：设备 GPS，仅用于获取当地天气与日出日落。"),
            note("长按时间卡片 1.5 秒可再次打开此页面。")
        ]))
    }

    @objc private func resetTiles() {
        settings.resetTiles()
        onSave?()
        let alert = UIAlertController(title: nil, message: "已恢复默认方块，保存后生效。", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default, handler: nil))
        present(alert, animated: true, completion: nil)
    }

    private func styleSegmented(_ control: UISegmentedControl) {
        control.tintColor = palette.accent
        control.setTitleTextAttributes([.foregroundColor: palette.numeral], for: .normal)
        control.setTitleTextAttributes([.foregroundColor: palette.page], for: .selected)
    }

    private func sectionTitle(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        label.textColor = palette.title
        return label
    }

    private func note(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.numberOfLines = 0
        label.font = UIFont.systemFont(ofSize: 12, weight: .regular)
        label.textColor = palette.unit
        return label
    }

    private func card(_ views: [UIView]) -> UIView {
        let container = UIView()
        container.backgroundColor = palette.tile
        container.layer.cornerRadius = 16
        container.layer.borderWidth = 1
        container.layer.borderColor = palette.border.cgColor

        let stack = UIStackView(arrangedSubviews: views)
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 16),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -16)
        ])

        return container
    }

    private func indexForAppearance(_ mode: AppearanceMode) -> Int {
        switch mode {
        case .day: return 1
        case .night: return 2
        default: return 0
        }
    }

    private func styleNavigationBar() {
        guard let navigationBar = navigationController?.navigationBar else { return }
        navigationBar.barStyle = palette.isDay ? .default : .black
        navigationBar.barTintColor = palette.card
        navigationBar.tintColor = palette.accent
        navigationBar.titleTextAttributes = [.foregroundColor: palette.numeral]
    }
}
