import SwiftUI
import CarPlay

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        if connectingSceneSession.role == .carTemplateApplication {
            let config = UISceneConfiguration(name: "CarPlay", sessionRole: connectingSceneSession.role)
            config.delegateClass = CarPlaySceneDelegate.self
            return config
        }
        let config = UISceneConfiguration(name: "Default", sessionRole: connectingSceneSession.role)
        return config
    }
}

@main
struct DeskOS27App: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

enum ActiveModal: Identifiable {
    case settings, editName, newReminder, newTimer, phoneCompanion
    var id: Int { hashValue }
}

struct ContentView: View {
    @StateObject private var state = DashboardState()
    @StateObject private var music = MusicManager()

    @State private var activeModal: ActiveModal? = nil
    @State private var nameInput = ""
    @State private var reminderTitle = ""
    @State private var reminderSub = "All day"
    @State private var customMinutes = "20"
    @State private var showPhotoPicker = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            HStack(spacing: 16) {
                LeftPanelView(
                    state: state,
                    onTapNewReminder: {
                        reminderTitle = ""
                        reminderSub = "All day"
                        activeModal = .newReminder
                    },
                    onTapProfile: { activeModal = .phoneCompanion }
                )
                .frame(maxWidth: .infinity)

                VStack(spacing: 16) {
                    TopRightClockCard(
                        state: state,
                        onTapSettings: { activeModal = .settings },
                        onTapTimer: {
                            if state.isTimerRunning {
                                state.cancelTimer()
                            } else {
                                customMinutes = "20"
                                activeModal = .newTimer
                            }
                        }
                    )
                    .frame(height: 118)

                    BottomRightMusicCard(music: music)
                        .frame(maxHeight: .infinity)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(16)

            if let modal = activeModal {
                Color.black.opacity(0.6)
                    .ignoresSafeArea()
                    .onTapGesture { activeModal = nil }

                ModalsView(
                    modal: modal,
                    state: state,
                    activeModal: $activeModal,
                    nameInput: $nameInput,
                    reminderTitle: $reminderTitle,
                    reminderSub: $reminderSub,
                    customMinutes: $customMinutes,
                    showPhotoPicker: $showPhotoPicker
                )
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: activeModal != nil)
        .sheet(isPresented: $showPhotoPicker) {
            ImagePicker(image: Binding(
                get: { state.avatarImage },
                set: { state.updateAvatar($0) }
            ))
        }
    }
}
