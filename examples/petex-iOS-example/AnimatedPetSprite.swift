//
//  AnimatedPetSprite.swift
//  petex-iOS-example
//
//  Created by Codex on 5/2/26.
//

import SwiftUI
import UIKit

private struct PetSpriteState: Hashable {
    let row: Int
    let frames: Int
    let duration: TimeInterval

    static let all: [PetSpriteState] = [
        .init(row: 0, frames: 6, duration: 1.10),
        .init(row: 1, frames: 8, duration: 1.06),
        .init(row: 2, frames: 8, duration: 1.06),
        .init(row: 3, frames: 4, duration: 0.70),
        .init(row: 4, frames: 5, duration: 0.84),
        .init(row: 5, frames: 8, duration: 1.22),
        .init(row: 6, frames: 6, duration: 1.01),
        .init(row: 7, frames: 6, duration: 0.82),
        .init(row: 8, frames: 6, duration: 1.03),
    ]
}

struct AnimatedPetSprite: View {
    let imageURL: URL?
    var cycleStates = true
    var cycleInterval: TimeInterval = 1.8

    @State private var spriteImage: UIImage?
    @State private var loadedURL: URL?
    @State private var isVisible = false

    var body: some View {
        ZStack {
            placeholder

            if let spriteImage {
                SpriteAnimatorView(
                    image: spriteImage,
                    seed: imageURL?.absoluteString.hashValue ?? 0,
                    cycleStates: cycleStates,
                    cycleInterval: cycleInterval,
                    isAnimating: isVisible
                )
            }
        }
        .frame(width: 144, height: 156)
        .task(id: imageURL) {
            await loadImage()
        }
        .onAppear {
            isVisible = true
        }
        .onDisappear {
            isVisible = false
        }
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(Color(uiColor: .tertiarySystemGroupedBackground))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(uiColor: .quaternarySystemFill))
                    .padding(16)
            }
            .redacted(reason: .placeholder)
    }

    @MainActor
    private func loadImage() async {
        guard let imageURL else {
            spriteImage = nil
            loadedURL = nil
            return
        }

        guard loadedURL != imageURL || spriteImage == nil else { return }

        if loadedURL != imageURL {
            spriteImage = nil
        }

        spriteImage = await SpriteSheetImageLoader.shared.image(for: imageURL)
        loadedURL = imageURL
    }
}

private actor SpriteSheetImageLoader {
    static let shared = SpriteSheetImageLoader()

    private let cache = NSCache<NSURL, UIImage>()
    private var inFlightTasks: [URL: Task<UIImage?, Never>] = [:]

    func image(for url: URL) async -> UIImage? {
        let cacheKey = url as NSURL
        if let cachedImage = cache.object(forKey: cacheKey) {
            return cachedImage
        }

        if let task = inFlightTasks[url] {
            return await task.value
        }

        let task = Task<UIImage?, Never> {
            var request = URLRequest(url: url)
            request.cachePolicy = .returnCacheDataElseLoad
            request.timeoutInterval = 30

            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse,
                      (200 ..< 300).contains(httpResponse.statusCode),
                      let image = UIImage(data: data) else {
                    return nil
                }

                return image
            } catch {
                return nil
            }
        }

        inFlightTasks[url] = task
        let image = await task.value
        inFlightTasks[url] = nil

        if let image {
            cache.setObject(image, forKey: cacheKey)
        }

        return image
    }
}

private struct SpriteAnimatorView: UIViewRepresentable {
    let image: UIImage
    let seed: Int
    let cycleStates: Bool
    let cycleInterval: TimeInterval
    let isAnimating: Bool

    func makeUIView(context: Context) -> SpriteAnimatorUIImageView {
        SpriteAnimatorUIImageView()
    }

    func updateUIView(_ uiView: SpriteAnimatorUIImageView, context: Context) {
        uiView.configure(
            image: image,
            seed: seed,
            cycleStates: cycleStates,
            cycleInterval: cycleInterval,
            isAnimating: isAnimating
        )
    }

    static func dismantleUIView(_ uiView: SpriteAnimatorUIImageView, coordinator: ()) {
        uiView.stop()
    }
}

private final class SpriteAnimatorUIImageView: UIView {
    private enum Constants {
        static let columns = 8
        static let rows = 9
        static let frameSize = CGSize(width: 192, height: 208)
    }

    private let imageView = UIImageView()
    private var animationTimer: Timer?
    private var stateFrames: [[UIImage]] = []
    private var currentStateIndex = 0

    private var currentSeed = 0
    private var currentCycleStates = true
    private var currentCycleInterval: TimeInterval = 1.8
    private var currentImageIdentifier: ObjectIdentifier?
    private var currentIsAnimating = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpImageView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUpImageView()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        imageView.frame = bounds
    }

    func configure(
        image: UIImage,
        seed: Int,
        cycleStates: Bool,
        cycleInterval: TimeInterval,
        isAnimating: Bool
    ) {
        let identifier = image.cgImage.map(ObjectIdentifier.init)
        let imageChanged = identifier != currentImageIdentifier
        let behaviorChanged = seed != currentSeed
            || cycleStates != currentCycleStates
            || cycleInterval != currentCycleInterval

        currentSeed = seed
        currentCycleStates = cycleStates
        currentCycleInterval = cycleInterval
        currentIsAnimating = isAnimating
        currentImageIdentifier = identifier

        if imageChanged {
            stateFrames = makeStateFrames(from: image)
        }

        if imageChanged || behaviorChanged {
            currentStateIndex = cycleStates
                ? normalizedStateSeed(seed)
                : 0
            applyCurrentState()
        }

        if isAnimating {
            start()
        } else {
            stop()
        }
    }

    func stop() {
        animationTimer?.invalidate()
        animationTimer = nil
        imageView.stopAnimating()
        if let firstFrame = stateFrames[safe: currentStateIndex]?.first {
            imageView.image = firstFrame
        }
    }

    private func setUpImageView() {
        clipsToBounds = true
        layer.cornerRadius = 24

        imageView.clipsToBounds = true
        imageView.contentMode = .scaleAspectFit
        imageView.layer.magnificationFilter = .nearest
        imageView.layer.minificationFilter = .nearest
        addSubview(imageView)
    }

    private func start() {
        guard currentIsAnimating else { return }

        applyCurrentState()

        animationTimer?.invalidate()
        animationTimer = nil

        guard currentCycleStates else { return }

        let timer = Timer(timeInterval: currentCycleInterval, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.currentStateIndex = (self.currentStateIndex + 1) % PetSpriteState.all.count
            self.applyCurrentState()
        }
        animationTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func applyCurrentState() {
        guard stateFrames.isEmpty == false else { return }

        let frames = stateFrames[safe: currentStateIndex] ?? []
        let state = PetSpriteState.all[currentStateIndex]

        imageView.stopAnimating()
        imageView.animationImages = frames
        imageView.animationDuration = state.duration
        imageView.animationRepeatCount = 0
        imageView.image = frames.first

        if currentIsAnimating, frames.isEmpty == false {
            imageView.startAnimating()
        }
    }

    private func normalizedStateSeed(_ seed: Int) -> Int {
        let unsigned = UInt(bitPattern: seed)
        return Int(unsigned % UInt(PetSpriteState.all.count))
    }

    private func makeStateFrames(from image: UIImage) -> [[UIImage]] {
        guard let cgImage = image.cgImage else { return [] }

        let frameWidth = Int(Constants.frameSize.width)
        let frameHeight = Int(Constants.frameSize.height)

        return PetSpriteState.all.map { state in
            (0..<state.frames).compactMap { frameIndex in
                let cropRect = CGRect(
                    x: frameIndex * frameWidth,
                    y: state.row * frameHeight,
                    width: frameWidth,
                    height: frameHeight
                )

                guard let cropped = cgImage.cropping(to: cropRect) else { return nil }
                return UIImage(cgImage: cropped, scale: image.scale, orientation: image.imageOrientation)
            }
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
