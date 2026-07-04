import SwiftUI

struct ContentView: View {
    @StateObject private var bluetooth = BluetoothManager()
    @State private var showAssignment = false
    @State private var showFirstTimeSetup = false
    @State private var firstTimeReading: WeightReading? = nil
    @AppStorage("backgroundNoticeSnoozedUntil") private var backgroundNoticeSnoozedUntil: Double = 0
    @State private var showBackgroundNotice = false
    @AppStorage("hasSeenSetupGuide") private var hasSeenSetupGuide = false
    @State private var showSetupGuide = false

    var body: some View {
        TabView {
            liveTab
                .tabItem {
                    Label("측정", systemImage: "scalemass")
                }

            MonthlyView(bluetooth: bluetooth)
                .tabItem {
                    Label("기록", systemImage: "calendar")
                }

            PeopleSettingsView(bluetooth: bluetooth)
                .tabItem {
                    Label("사람", systemImage: "person.2")
                }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showAssignment) {
            AssignmentView(bluetooth: bluetooth, people: bluetooth.people) {
                showAssignment = false
            }
        }
        .onAppear {
            if !bluetooth.unassignedReadings.isEmpty && !bluetooth.people.isEmpty {
                showAssignment = true
            }
            if !hasSeenSetupGuide {
                showSetupGuide = true
            } else if Date().timeIntervalSince1970 > backgroundNoticeSnoozedUntil {
                showBackgroundNotice = true
            }
        }
        .sheet(isPresented: $showSetupGuide, onDismiss: {
            hasSeenSetupGuide = true
            if Date().timeIntervalSince1970 > backgroundNoticeSnoozedUntil {
                showBackgroundNotice = true
            }
        }) {
            SetupGuideView {
                showSetupGuide = false
            }
        }
        .sheet(isPresented: $showBackgroundNotice) {
            BackgroundNoticeView(
                onConfirm: {
                    // 영구 숨김
                    backgroundNoticeSnoozedUntil = Date.distantFuture.timeIntervalSince1970
                    showBackgroundNotice = false
                },
                onSnooze: {
                    // 30일 후 다시 표시
                    backgroundNoticeSnoozedUntil = Date().addingTimeInterval(30 * 24 * 3600).timeIntervalSince1970
                    showBackgroundNotice = false
                }
            )
        }
        .onChange(of: bluetooth.stableReading) { reading in
            guard let reading = reading else { return }
            if bluetooth.people.isEmpty {
                firstTimeReading = reading
                showFirstTimeSetup = true
            }
        }
        .sheet(isPresented: $showFirstTimeSetup) {
            if let reading = firstTimeReading {
                FirstTimeSetupView(reading: reading) { person in
                    bluetooth.addPerson(person)
                    bluetooth.assign(reading: reading, to: person)
                    showFirstTimeSetup = false
                }
            }
        }
    }

    private var liveTab: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                header
                    .padding(.top, 20)

                Spacer()
                weightDisplay
                Spacer()

                statusBar
                    .padding(.bottom, 12)
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 4) {
            Text("WeightTrack")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text("샤오미 체중계 직접 연결")
                .font(.caption)
                .foregroundColor(.gray)
        }
    }

    // MARK: - Weight Display

    private var weightDisplay: some View {
        ZStack {
            // Outer pulse ring
            Circle()
                .stroke(ringColor.opacity(0.15), lineWidth: 2)
                .frame(width: 280, height: 280)
                .scaleEffect(bluetooth.liveReading != nil ? 1.08 : 1.0)
                .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true),
                           value: bluetooth.liveReading != nil)

            // Main ring
            Circle()
                .stroke(ringColor, lineWidth: 4)
                .frame(width: 260, height: 260)
                .animation(.easeInOut(duration: 0.4), value: ringColor)

            VStack(spacing: 8) {
                weightText
                unitText

                if let reading = bluetooth.liveReading, reading.isStabilized {
                    stableLabel
                }
            }
        }
    }

    private var weightText: some View {
        Group {
            if let reading = bluetooth.liveReading {
                Text(reading.formattedWeight)
                    .font(.system(size: 80, weight: .ultraLight, design: .rounded))
                    .foregroundColor(.white)
                    .contentTransition(.numericText(countsDown: false))
                    .animation(.spring(response: 0.3, dampingFraction: 0.8), value: reading.weight)
            } else {
                Text("--.-")
                    .font(.system(size: 80, weight: .ultraLight, design: .rounded))
                    .foregroundColor(.gray.opacity(0.4))
            }
        }
    }

    private var unitText: some View {
        Text("kg")
            .font(.system(size: 24, weight: .light, design: .rounded))
            .foregroundColor(bluetooth.liveReading != nil ? .white.opacity(0.7) : .gray.opacity(0.3))
    }

    private var stableLabel: some View {
        Text("확정")
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(.green)
            .padding(.horizontal, 14)
            .padding(.vertical, 5)
            .background(Color.green.opacity(0.18))
            .clipShape(Capsule())
            .transition(.scale.combined(with: .opacity))
    }

    private var ringColor: Color {
        guard let reading = bluetooth.liveReading else { return Color.gray.opacity(0.3) }
        return reading.isStabilized ? .green : .blue
    }

    // MARK: - Status Bar

    private var statusBar: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(bluetooth.isScanning ? Color.green : Color.red)
                .frame(width: 7, height: 7)

            Text(statusText)
                .font(.caption)
                .foregroundColor(.gray)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.05))
        .clipShape(Capsule())
    }

    private var statusText: String {
        switch bluetooth.bluetoothState {
        case .poweredOff: return "블루투스 꺼짐"
        case .unauthorized: return "블루투스 권한 없음"
        case .poweredOn:
            if bluetooth.liveReading != nil {
                return "체중계 신호 수신 중"
            }
            return "체중계 대기 중... (올라서세요)"
        default: return "초기화 중..."
        }
    }

}

// MARK: - History Row (unused, kept for reference)

struct HistoryRow: View {
    let reading: WeightReading

    var body: some View {
        HStack {
            Text(reading.formattedWeight + " kg")
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .foregroundColor(.white)

            Spacer()

            Text(reading.formattedTime)
                .font(.caption)
                .foregroundColor(.gray)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
}

// MARK: - Background Notice

struct BackgroundNoticeView: View {
    let onConfirm: () -> Void
    let onSnooze: () -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: 24) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 52))
                        .foregroundColor(.orange)

                    VStack(spacing: 10) {
                        Text("앱을 완전히 종료하지 마세요")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)

                        Text("앱을 스와이프해서 완전히 끄면\n체중계 신호를 받을 수 없습니다.")
                            .font(.system(size: 15))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                    }

                    VStack(spacing: 12) {
                        noticeRow(icon: "checkmark.circle.fill", color: .green,
                                  text: "홈 화면으로만 나가기 → 백그라운드에서 자동 측정")
                        noticeRow(icon: "xmark.circle.fill", color: .red,
                                  text: "앱 스와이프 종료 → 체중 측정 불가")
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 24)

                Spacer()

                VStack(spacing: 12) {
                    Button(action: onConfirm) {
                        Text("이해했어요")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    Button(action: onSnooze) {
                        Text("한달동안 보지않기")
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func noticeRow(icon: String, color: Color, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.system(size: 18))
                .frame(width: 24)
            Text(text)
                .font(.system(size: 14))
                .foregroundColor(.white.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
    }
}

#Preview {
    ContentView()
}
