import UIKit

/// 翻页钟式的内容容器。切换内容时上半页先向下翻走，下半页跟着翻下，结束后换回真实视图。
/// 传 nil 表示翻回透明内容，露出下面的环境方块；baseline 是「当前可见但不在本容器里」的内容，
/// 用来做第一次翻页的旧页快照。快照用 layer.render(in:) 生成，因此内容视图必须已完成布局。
final class FlipView: UIView {

    private let topHalf = UIImageView()
    private let bottomHalf = UIImageView()
    private let flap = UIImageView()
    private let emptyView = UIView()
    private var current: UIView?
    private var isFlipping = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let halfHeight = bounds.height / 2.0
        topHalf.frame = CGRect(x: 0, y: 0, width: bounds.width, height: halfHeight)
        bottomHalf.frame = CGRect(x: 0, y: halfHeight, width: bounds.width, height: halfHeight)
        current?.frame = bounds
        if !isFlipping {
            flap.bounds = CGRect(x: 0, y: 0, width: bounds.width, height: halfHeight)
            flap.layer.anchorPoint = CGPoint(x: 0.5, y: 1.0)
            flap.layer.position = CGPoint(x: bounds.midX, y: halfHeight)
        }
    }

    func setContent(_ view: UIView?, animated: Bool, baseline: UIView? = nil, completion: (() -> Void)? = nil) {
        let target = view ?? emptyView
        let old = current ?? baseline
        guard animated, let old = old, old !== target, !isFlipping,
              bounds.width > 0, bounds.height > 0 else {
            swap(to: target)
            completion?()
            return
        }
        isFlipping = true
        target.frame = bounds
        target.layoutIfNeeded()
        old.layoutIfNeeded()

        let oldImage = snapshot(of: old)
        let newImage = snapshot(of: target)
        let halfHeight = bounds.height / 2.0
        let hidesOld = old === current

        topHalf.image = oldImage.topHalf
        bottomHalf.image = oldImage.bottomHalf
        flap.image = oldImage.topHalf
        flap.bounds = CGRect(x: 0, y: 0, width: bounds.width, height: halfHeight)
        flap.layer.anchorPoint = CGPoint(x: 0.5, y: 1.0)
        flap.layer.position = CGPoint(x: bounds.midX, y: halfHeight)
        flap.layer.transform = CATransform3DIdentity
        topHalf.isHidden = false
        bottomHalf.isHidden = false
        flap.isHidden = false
        if hidesOld {
            old.isHidden = true
        }

        let phase: TimeInterval = 0.2
        UIView.animate(withDuration: phase, delay: 0, options: [.curveEaseIn], animations: {
            self.flap.layer.transform = CATransform3DMakeRotation(-CGFloat.pi / 2.0, 1, 0, 0)
        }, completion: { _ in
            self.topHalf.image = newImage.topHalf
            self.bottomHalf.image = newImage.bottomHalf
            self.flap.image = newImage.bottomHalf
            self.flap.layer.anchorPoint = CGPoint(x: 0.5, y: 0.0)
            self.flap.layer.position = CGPoint(x: self.bounds.midX, y: halfHeight)
            self.flap.layer.transform = CATransform3DMakeRotation(CGFloat.pi / 2.0, 1, 0, 0)
            UIView.animate(withDuration: phase, delay: 0, options: [.curveEaseOut], animations: {
                self.flap.layer.transform = CATransform3DIdentity
            }, completion: { _ in
                self.swap(to: target)
                self.isFlipping = false
                completion?()
            })
        })
    }

    private func swap(to target: UIView) {
        current?.removeFromSuperview()
        addSubview(target)
        target.frame = bounds
        target.isHidden = false
        current = target
        hideHalves()
    }

    private func hideHalves() {
        topHalf.isHidden = true
        bottomHalf.isHidden = true
        flap.isHidden = true
        flap.layer.transform = CATransform3DIdentity
    }

    private func snapshot(of view: UIView) -> UIImage {
        let renderer = UIGraphicsImageRenderer(bounds: view.bounds)
        return renderer.image { context in
            view.layer.render(in: context.cgContext)
        }
    }

    private func configure() {
        clipsToBounds = true
        isUserInteractionEnabled = false
        for imageView in [topHalf, bottomHalf, flap] {
            imageView.contentMode = .scaleToFill
            imageView.isHidden = true
            imageView.isUserInteractionEnabled = false
            addSubview(imageView)
        }
        var perspective = CATransform3DIdentity
        perspective.m34 = -1.0 / 600.0
        layer.sublayerTransform = perspective
    }
}

private extension UIImage {
    var topHalf: UIImage? {
        return half(from: 0)
    }

    var bottomHalf: UIImage? {
        return half(from: 1)
    }

    private func half(from index: Int) -> UIImage? {
        guard let cgImage = cgImage else { return nil }
        let height = cgImage.height / 2
        let rect = CGRect(x: 0, y: index == 0 ? 0 : height, width: cgImage.width, height: height)
        guard let cropped = cgImage.cropping(to: rect) else { return nil }
        return UIImage(cgImage: cropped, scale: scale, orientation: imageOrientation)
    }
}