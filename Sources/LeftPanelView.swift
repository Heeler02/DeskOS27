import SwiftUI

struct LeftPanelView: View {
    @ObservedObject var state: DashboardState
    var onTapNewReminder: () -> Void
    var onTapProfile: () -> Void

    private let cols = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 14) {
                // Header: Avatar + Welcome, Name!
                HStack(spacing: 12) {
                    Button(action: onTapProfile) {
                        if let img = state.avatarImage {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 44, height: 44)
                                .clipShape(Circle())
                        } else {
                            ZStack {
                                Circle().fill(Color.white.opacity(0.18))
                                Image(systemName: "person.fill")
                                    .foregroundColor(.white.opacity(0.85))
                                    .font(.system(size: 20))
                            }
                            .frame(width: 44, height: 44)
                        }
                    }
                    .buttonStyle(.plain)

                    Text("Welcome, \(state.userName)!")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                // Live Weather Row
                HStack(spacing: 10) {
                    Image(systemName: state.weatherSymbol)
                        .symbolRenderingMode(.multicolor)
                        .font(.system(size: 28))
                    Text("\(state.city) \(state.tempText)")
                        .font(.system(size: 22, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                }

                // Reminders Section
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Reminders (\(state.reminders.count))")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Spacer()
                        Button(action: onTapNewReminder) {
                            Text("New")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 5)
                                .background(Color(red: 0.25, green: 0.62, blue: 0.98))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    if state.reminders.isEmpty {
                        Text("no reminders set! set one in app or by clicking new!")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.7))
                            .frame(maxWidth: .infinity, minHeight: 62, alignment: .center)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)
                            .background(Color.white.opacity(0.08))
                            .cornerRadius(16)
                    } else {
                        HStack(spacing: 8) {
                            let idx = min(state.selectedReminderIndex, state.reminders.count - 1)
                            let item = state.reminders[idx]
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                Text(item.subtitle)
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundColor(.white.opacity(0.65))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.12))
                            .cornerRadius(16)
                            .onTapGesture {
                                withAnimation(.spring()) {
                                    state.selectedReminderIndex = (idx + 1) % state.reminders.count
                                }
                            }
                            .onLongPressGesture {
                                withAnimation { state.removeReminder(at: idx) }
                            }

                            VStack(spacing: 5) {
                                ForEach(0..<min(state.reminders.count, 5), id: \.self) { dot in
                                    Circle()
                                        .fill(dot == idx ? Color.white : Color.white.opacity(0.3))
                                        .frame(width: 6, height: 6)
                                }
                            }
                        }
                    }
                }

                Spacer(minLength: 4)

                // Bottom Calendar + Dot Matrix
                HStack(alignment: .center, spacing: 14) {
                    CalendarBadgeView()
                    CalendarDotGridView()
                }
            }
            .padding(20)
        }
    }
}

struct CalendarBadgeView: View {
    private var dayString: String {
        let day = Calendar.current.component(.day, from: Date())
        return "\(day)"
    }

    var body: some View {
        VStack(spacing: 0) {
            Color.red.frame(height: 18)
            ZStack {
                Color.white.opacity(0.92)
                Text(dayString)
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .foregroundColor(.black)
            }
        }
        .frame(width: 68, height: 72)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct CalendarDotGridView: View {
    private let cols = Array(repeating: GridItem(.fixed(11), spacing: 6), count: 7)

    var body: some View {
        let cal = Calendar.current
        let now = Date()
        let today = cal.component(.day, from: now)
        let daysInMonth = cal.range(of: .day, in: .month, for: now)?.count ?? 30

        LazyVGrid(columns: cols, spacing: 6) {
            ForEach(1...daysInMonth, id: \.self) { day in
                Circle()
                    .fill(day == today ? Color.red : Color.white.opacity(0.28))
                    .frame(width: 11, height: 11)
                    .shadow(color: day == today ? Color.red.opacity(0.8) : .clear, radius: 4)
            }
        }
    }
}
