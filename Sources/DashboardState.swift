import SwiftUI
import CoreLocation

struct ReminderItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var subtitle: String = "All day"
}

class DashboardState: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var userName: String = "Guest"
    @Published var avatarImage: UIImage? = nil
    @Published var city: String = "North Tonawanda"
    @Published var tempText: String = "--°"
    @Published var weatherSymbol: String = "cloud.sun.fill"
    @Published var reminders: [ReminderItem] = []
    @Published var selectedReminderIndex: Int = 0
    @Published var timerRemaining: Int = 0
    @Published var timerEndText: String = ""
    @Published var isTimerRunning: Bool = false

    private let locManager = CLLocationManager()
    private var countdown: Timer?

    override init() {
        super.init()
        if let savedName = UserDefaults.standard.string(forKey: "dos_name"), !savedName.isEmpty {
            userName = savedName
        }
        if let data = UserDefaults.standard.data(forKey: "dos_rems"),
           let decoded = try? JSONDecoder().decode([ReminderItem].self, from: data) {
            reminders = decoded
        }
        if let imgData = UserDefaults.standard.data(forKey: "dos_avatar") {
            avatarImage = UIImage(data: imgData)
        }
        locManager.delegate = self
        locManager.requestWhenInUseAuthorization()
        locManager.requestLocation()
        fetchWeather(lat: 43.0387, lon: -78.8642)
    }

    func updateName(_ name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        userName = clean.isEmpty ? "Guest" : clean
        UserDefaults.standard.set(userName, forKey: "dos_name")
    }

    func updateAvatar(_ image: UIImage?) {
        avatarImage = image
        if let data = image?.jpegData(compressionQuality: 0.8) {
            UserDefaults.standard.set(data, forKey: "dos_avatar")
        }
    }

    func addReminder(_ title: String, subtitle: String = "All day") {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        reminders.insert(ReminderItem(title: clean, subtitle: subtitle), at: 0)
        selectedReminderIndex = 0
        saveReminders()
    }

    func removeReminder(at index: Int) {
        guard reminders.indices.contains(index) else { return }
        reminders.remove(at: index)
        selectedReminderIndex = min(selectedReminderIndex, max(0, reminders.count - 1))
        saveReminders()
    }

    private func saveReminders() {
        if let data = try? JSONEncoder().encode(reminders) {
            UserDefaults.standard.set(data, forKey: "dos_rems")
        }
    }

    func startTimer(minutes: Int) {
        timerRemaining = max(1, minutes) * 60
        isTimerRunning = true
        let end = Date().addingTimeInterval(TimeInterval(timerRemaining))
        let fmt = DateFormatter()
        fmt.dateFormat = "h:mm"
        timerEndText = "ends at \(fmt.string(from: end))"
        countdown?.invalidate()
        countdown = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] t in
            guard let self = self else { return }
            if self.timerRemaining > 0 {
                self.timerRemaining -= 1
            } else {
                self.isTimerRunning = false
                t.invalidate()
            }
        }
    }

    func cancelTimer() {
        countdown?.invalidate()
        isTimerRunning = false
        timerRemaining = 0
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.first else { return }
        CLGeocoder().reverseGeocodeLocation(loc) { [weak self] marks, _ in
            if let locality = marks?.first?.locality {
                DispatchQueue.main.async { self?.city = locality }
            }
        }
        fetchWeather(lat: loc.coordinate.latitude, lon: loc.coordinate.longitude)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}

    private func fetchWeather(lat: Double, lon: Double) {
        let urlStr = "https://open-meteo.com"
        guard let url = URL(string: urlStr) else { return }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let cw = json["current_weather"] as? [String: Any],
                  let temp = cw["temperature"] as? Double else { return }
            DispatchQueue.main.async {
                self?.tempText = "\(Int(round(temp)))"
            }
        }.resume()
    }
}
