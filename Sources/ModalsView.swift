import SwiftUI

struct ModalsView: View {
    let modal: ActiveModal
    @ObservedObject var state: DashboardState
    @Binding var activeModal: ActiveModal?
    @Binding var nameInput: String
    @Binding var reminderTitle: String
    @Binding var reminderSub: String
    @Binding var customMinutes: String
    @Binding var showPhotoPicker: Bool
    @State private var cityInput: String = ""

    var body: some View {
        switch modal {
        case .settings:
            LiquidGlassCard(cornerRadius: 28) {
                VStack(spacing: 12) {
                    HStack {
                        Button(action: { activeModal = nil }) {
                            Image(systemName: "arrow.left").font(.system(size: 18, weight: .bold)).foregroundColor(.white)
                        }
                        Spacer()
                        Text("Settings").font(.system(size: 18, weight: .bold, design: .rounded)).foregroundColor(.white)
                        Spacer()
                        Color.clear.frame(width: 18, height: 18)
                    }
                    Button(action: { nameInput = state.userName; activeModal = .editName }) {
                        Text("Edit name").font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 9).background(Color.white.opacity(0.14)).clipShape(Capsule())
                    }
                    HStack(spacing: 6) {
                        TextField("Enter city", text: $cityInput)
                            .font(.system(size: 13, weight: .medium, design: .rounded)).foregroundColor(.white)
                            .padding(.horizontal, 12).padding(.vertical, 8).background(Color.white.opacity(0.14)).clipShape(Capsule())
                        Button(action: {
                            let target = cityInput
                            activeModal = nil
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                state.setCityByName(target)
                            }
                        }) {
                            Text("Set")
                                .font(.system(size: 13, weight: .bold, design: .rounded)).foregroundColor(.white)
                                .padding(.horizontal, 14).padding(.vertical, 8).background(Color(red: 0.25, green: 0.62, blue: 0.98)).clipShape(Capsule())
                        }
                        Button(action: {
                            activeModal = nil
                            state.requestGPS()
                        }) {
                            Image(systemName: "location.fill").font(.system(size: 13)).foregroundColor(.white)
                                .padding(8).background(Color.white.opacity(0.18)).clipShape(Circle())
                        }
                    }
                    Button(action: { activeModal = .phoneCompanion }) {
                        Text("Open More Settings In App!").font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(.white.opacity(0.9))
                            .frame(maxWidth: .infinity).padding(.vertical, 9).background(Color.white.opacity(0.1)).clipShape(Capsule())
                    }
                }
                .padding(20)
            }
            .frame(width: 310)
            .onAppear { cityInput = "" }

        case .editName:
            LiquidGlassCard(cornerRadius: 28) {
                VStack(spacing: 14) {
                    HStack {
                        Button(action: { activeModal = .settings }) {
                            Image(systemName: "arrow.left").font(.system(size: 18, weight: .bold)).foregroundColor(.white)
                        }
                        Spacer()
                        Text("Name").font(.system(size: 18, weight: .bold, design: .rounded)).foregroundColor(.white)
                        Spacer()
                        Color.clear.frame(width: 18, height: 18)
                    }
                    TextField("Guest", text: $nameInput)
                        .font(.system(size: 16, weight: .semibold, design: .rounded)).foregroundColor(.white).multilineTextAlignment(.center)
                        .padding(.vertical, 10).padding(.horizontal, 14).background(Color.white.opacity(0.14)).clipShape(Capsule())
                    Button(action: { state.updateName(nameInput); activeModal = nil }) {
                        Text("Change").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(.white)
                            .padding(.horizontal, 28).padding(.vertical, 9).background(Color(red: 0.25, green: 0.62, blue: 0.98)).clipShape(Capsule())
                    }
                }
                .padding(22)
            }
            .frame(width: 300)

        case .newReminder:
            LiquidGlassCard(cornerRadius: 28) {
                VStack(spacing: 12) {
                    Text("New Reminder").font(.system(size: 18, weight: .bold, design: .rounded)).foregroundColor(.white)
                    TextField("e.g. Do duolingo", text: $reminderTitle).padding(10).background(Color.white.opacity(0.12)).cornerRadius(12).foregroundColor(.white)
                    TextField("Time (e.g. All day)", text: $reminderSub).padding(10).background(Color.white.opacity(0.12)).cornerRadius(12).foregroundColor(.white)
                    HStack(spacing: 12) {
                        Button("Cancel") { activeModal = nil }.foregroundColor(.white.opacity(0.7))
                        Button("Add") { state.addReminder(reminderTitle, subtitle: reminderSub); activeModal = nil }
                            .font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(.white)
                            .padding(.horizontal, 20).padding(.vertical, 8).background(Color(red: 0.25, green: 0.62, blue: 0.98)).clipShape(Capsule())
                    }
                }
                .padding(22)
            }
            .frame(width: 300)

        case .newTimer:
            LiquidGlassCard(cornerRadius: 28) {
                VStack(spacing: 14) {
                    Text("Set Timer").font(.system(size: 18, weight: .bold, design: .rounded)).foregroundColor(.white)
                    HStack(spacing: 8) {
                        ForEach([5, 10, 20, 30], id: \.self) { m in
                            Button("\(m)m") { state.startTimer(minutes: m); activeModal = nil }
                                .font(.system(size: 14, weight: .bold, design: .rounded)).foregroundColor(.white)
                                .padding(.horizontal, 12).padding(.vertical, 8).background(Color.white.opacity(0.14)).clipShape(Capsule())
                        }
                    }
                    HStack {
                        TextField("Minutes", text: $customMinutes).keyboardType(.numberPad).padding(10).background(Color.white.opacity(0.12)).cornerRadius(12).foregroundColor(.white)
                        Button("Start") { if let val = Int(customMinutes), val > 0 { state.startTimer(minutes: val) }; activeModal = nil }
                            .font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(.white)
                            .padding(.horizontal, 18).padding(.vertical, 10).background(Color(red: 0.96, green: 0.72, blue: 0.28)).clipShape(Capsule())
                    }
                }
                .padding(22)
            }
            .frame(width: 310)

        case .phoneCompanion:
            LiquidGlassCard(cornerRadius: 28) {
                VStack(spacing: 14) {
                    Text("iPhone App Setup").font(.system(size: 18, weight: .bold, design: .rounded)).foregroundColor(.white)
                    Button(action: { showPhotoPicker = true }) {
                        Label("Choose Profile Photo", systemImage: "photo.on.rectangle")
                            .font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 10).background(Color(red: 0.25, green: 0.62, blue: 0.98)).clipShape(Capsule())
                    }
                    Button("Done") { activeModal = nil }.foregroundColor(.white.opacity(0.8))
                }
                .padding(22)
            }
            .frame(width: 300)
        }
    }
}

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.presentationMode) var presentationMode

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let uiImage = info[.originalImage] as? UIImage { parent.image = uiImage }
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}
