import UIKit
import CarPlay
import Combine

class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    private var interfaceController: CPInterfaceController?
    private var state = DashboardState()
    private var music = MusicManager()
    private var cancellables = Set<AnyCancellable>()

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = interfaceController
        updateGridTemplate()

        Publishers.CombineLatest4(state.$city, state.$tempText, state.$reminders, music.$title)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _, _, _, _ in self?.updateGridTemplate() }
            .store(in: &cancellables)
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController
    ) {
        self.interfaceController = nil
        cancellables.removeAll()
    }

    private func updateGridTemplate() {
        let greetingTile = makeGlassTile(
            symbol: state.weatherSymbol,
            topColor: UIColor(red: 0.16, green: 0.45, blue: 0.85, alpha: 0.85),
            bottomColor: UIColor(red: 0.08, green: 0.18, blue: 0.38, alpha: 0.9)
        )
        let weatherBtn = CPGridButton(
            titleVariants: ["\(state.city) \(state.tempText)°"],
            image: greetingTile
        ) { _ in }

        let musicTile = music.artwork.map { roundArtwork($0) } ?? makeGlassTile(
            symbol: "music.note",
            topColor: UIColor(red: 0.48, green: 0.28, blue: 0.78, alpha: 0.85),
            bottomColor: UIColor(red: 0.78, green: 0.48, blue: 0.34, alpha: 0.9)
        )
        let musicBtn = CPGridButton(
            titleVariants: [music.title == "Nothing" ? "Nothing's playing!" : music.title],
            image: musicTile
        ) { [weak self] _ in
            self?.interfaceController?.pushTemplate(CPNowPlayingTemplate.shared, animated: true)
        }

        let remTile = makeGlassTile(
            symbol: "checklist",
            topColor: UIColor(red: 0.20, green: 0.62, blue: 0.96, alpha: 0.85),
            bottomColor: UIColor(red: 0.10, green: 0.25, blue: 0.48, alpha: 0.9)
        )
        let remLabel = state.reminders.isEmpty
            ? "Reminders (0)"
            : "\(state.reminders[0].title) (\(state.reminders.count))"
        let remBtn = CPGridButton(titleVariants: [remLabel], image: remTile) { [weak self] _ in
            self?.showRemindersList()
        }

        let timerTile = makeGlassTile(
            symbol: state.isTimerRunning ? "timer.circle.fill" : "timer",
            topColor: UIColor(red: 0.95, green: 0.68, blue: 0.22, alpha: 0.85),
            bottomColor: UIColor(red: 0.55, green: 0.32, blue: 0.08, alpha: 0.9)
        )
        let timerLabel = state.isTimerRunning
            ? "\(state.timerRemaining / 60):\(String(format: "%02d", state.timerRemaining % 60))"
            : "20m Timer"
        let timerBtn = CPGridButton(titleVariants: [timerLabel], image: timerTile) { [weak self] _ in
            guard let self = self else { return }
            if self.state.isTimerRunning {
                self.state.cancelTimer()
            } else {
                self.state.startTimer(minutes: 20)
            }
            self.updateGridTemplate()
        }

        let grid = CPGridTemplate(
            title: "Welcome, \(state.userName)!",
            gridButtons: [weatherBtn, musicBtn, remBtn, timerBtn]
        )
        interfaceController?.setRootTemplate(grid, animated: false)
    }

    private func showRemindersList() {
        let items: [CPListItem] = state.reminders.isEmpty
            ? [CPListItem(text: "No reminders set!", detailText: "Add reminders in the DeskOS 27 app")]
            : state.reminders.map { CPListItem(text: $0.title, detailText: $0.subtitle, image: UIImage(systemName: "circle")) }
        let list = CPListTemplate(title: "Reminders", sections: [CPListSection(items: items)])
        interfaceController?.pushTemplate(list, animated: true)
    }

    private func makeGlassTile(symbol: String, topColor: UIColor, bottomColor: UIColor) -> UIImage {
        let size = CGSize(width: 96, height: 96)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let rect = CGRect(origin: .zero, size: size)
            let path = UIBezierPath(roundedRect: rect.insetBy(dx: 2, dy: 2), cornerRadius: 26)
            path.addClip()

            let colors = [topColor.cgColor, bottomColor.cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: nil) {
                ctx.cgContext.drawLinearGradient(grad, start: .zero, end: CGPoint(x: size.width, y: size.height), options: [])
            }

            UIColor.white.withAlphaComponent(0.45).setStroke()
            path.lineWidth = 2.0
            path.stroke()

            let cfg = UIImage.SymbolConfiguration(pointSize: 38, weight: .bold)
            if let icon = UIImage(systemName: symbol, withConfiguration: cfg)?.withTintColor(.white, renderingMode: .alwaysOriginal) {
                let iconRect = CGRect(
                    x: (size.width - icon.size.width) * 0.5,
                    y: (size.height - icon.size.height) * 0.5,
                    width: icon.size.width,
                    height: icon.size.height
                )
                icon.draw(in: iconRect)
            }
        }
    }

    private func roundArtwork(_ image: UIImage) -> UIImage {
        let size = CGSize(width: 96, height: 96)
        return UIGraphicsImageRenderer(size: size).image { _ in
            let rect = CGRect(origin: .zero, size: size)
            let path = UIBezierPath(roundedRect: rect.insetBy(dx: 2, dy: 2), cornerRadius: 26)
            path.addClip()
            image.draw(in: rect)
            UIColor.white.withAlphaComponent(0.45).setStroke()
            path.lineWidth = 2.0
            path.stroke()
        }
    }
}
