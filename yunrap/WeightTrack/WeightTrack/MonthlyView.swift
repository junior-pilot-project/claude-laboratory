import SwiftUI

struct MonthlyView: View {
    @ObservedObject var bluetooth: BluetoothManager
    @State private var displayMonth: Date = Date()
    @State private var showClearConfirm = false
    @State private var selectedDay: Int? = nil

    private let calendar = Calendar.current

    // 하루에 여러 개 측정값 모두 보관
    private var allMonthReadings: [Int: [WeightReading]] {
        let comps = calendar.dateComponents([.year, .month], from: displayMonth)
        var result: [Int: [WeightReading]] = [:]
        for reading in bluetooth.history {
            let r = calendar.dateComponents([.year, .month, .day], from: reading.timestamp)
            if r.year == comps.year && r.month == comps.month, let day = r.day {
                result[day, default: []].append(reading)
            }
        }
        return result
    }

    // 캘린더 셀 표시용 — 하루 중 첫 번째 기록
    private var monthReadings: [Int: WeightReading] {
        allMonthReadings.compactMapValues { $0.first }
    }

    private var selectedDayReadings: [WeightReading] {
        guard let day = selectedDay else { return [] }
        return allMonthReadings[day] ?? []
    }

    private var daysInMonth: Int {
        calendar.range(of: .day, in: .month, for: displayMonth)?.count ?? 30
    }

    private var firstWeekday: Int {
        var comps = calendar.dateComponents([.year, .month], from: displayMonth)
        comps.day = 1
        let firstDay = calendar.date(from: comps)!
        return calendar.component(.weekday, from: firstDay) - 1
    }

    private var monthTitle: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy년 M월"
        f.locale = Locale(identifier: "ko_KR")
        return f.string(from: displayMonth)
    }

    private var isCurrentMonth: Bool {
        let now = calendar.dateComponents([.year, .month], from: Date())
        let cur = calendar.dateComponents([.year, .month], from: displayMonth)
        return now.year == cur.year && now.month == cur.month
    }

    private var todayDay: Int {
        calendar.component(.day, from: Date())
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    navigationHeader
                        .padding(.top, 8)

                    weekdayHeader
                        .padding(.top, 12)
                        .padding(.bottom, 8)

                    calendarGrid

                    if !monthReadings.isEmpty {
                        monthSummary
                            .padding(.top, 16)
                            .padding(.horizontal, 16)
                    }

                    // 선택한 날 리스트
                    if let day = selectedDay, !selectedDayReadings.isEmpty {
                        dayDetailSection(day: day)
                            .padding(.top, 20)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 20)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            // 오늘 날짜 기본 선택
            if isCurrentMonth && allMonthReadings[todayDay] != nil {
                selectedDay = todayDay
            }
        }
        .onChange(of: displayMonth) { _ in
            selectedDay = nil
        }
        .confirmationDialog("전체 기록을 삭제할까요?", isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("전체 삭제", role: .destructive) {
                bluetooth.clearHistory()
                selectedDay = nil
            }
            Button("취소", role: .cancel) {}
        }
    }

    // MARK: - Header

    private var navigationHeader: some View {
        HStack {
            Button(action: { changeMonth(-1) }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
            }

            Spacer()

            Text(monthTitle)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Spacer()

            Button(action: { changeMonth(1) }) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(isCurrentMonth ? .gray.opacity(0.3) : .white)
                    .frame(width: 44, height: 44)
            }
            .disabled(isCurrentMonth)
        }
        .padding(.horizontal, 8)
        .overlay(alignment: .bottom) {
            if !bluetooth.history.isEmpty {
                Button(action: { showClearConfirm = true }) {
                    Text("전체 삭제")
                        .font(.caption)
                        .foregroundColor(.red.opacity(0.7))
                }
                .offset(y: 28)
            }
        }
        .padding(.bottom, bluetooth.history.isEmpty ? 0 : 20)
    }

    private var weekdayHeader: some View {
        HStack(spacing: 0) {
            ForEach(["일", "월", "화", "수", "목", "금", "토"], id: \.self) { day in
                Text(day)
                    .font(.caption2)
                    .foregroundColor(.gray)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 8)
    }

    // MARK: - Calendar Grid

    private var calendarGrid: some View {
        let rows = Int(ceil(Double(firstWeekday + daysInMonth) / 7.0))

        return LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7),
            spacing: 6
        ) {
            ForEach(0..<rows * 7, id: \.self) { index in
                let day = index - firstWeekday + 1
                if day < 1 || day > daysInMonth {
                    Color.clear.frame(height: 60)
                } else {
                    dayCell(
                        day: day,
                        reading: monthReadings[day],
                        isToday: isCurrentMonth && day == todayDay,
                        isSelected: selectedDay == day
                    )
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedDay = selectedDay == day ? nil : day
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 8)
    }

    private func dayCell(day: Int, reading: WeightReading?, isToday: Bool, isSelected: Bool) -> some View {
        VStack(spacing: 3) {
            Text("\(day)")
                .font(.system(size: 13, weight: isToday || isSelected ? .bold : reading != nil ? .semibold : .regular))
                .foregroundColor(isSelected ? .black : isToday ? .blue : reading != nil ? .white : .gray.opacity(0.4))

            if let reading = reading {
                Text(reading.formattedWeight)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundColor(isSelected ? .black.opacity(0.7) : .green)
            } else {
                Spacer().frame(height: 13)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 60)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(
                    isSelected ? Color.white :
                    reading != nil ? Color.green.opacity(0.12) :
                    Color.white.opacity(0.03)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(isToday && !isSelected ? Color.blue.opacity(0.5) : Color.clear, lineWidth: 1)
                )
        )
    }

    // MARK: - Month Summary

    private var monthSummary: some View {
        let weights = monthReadings.values.map(\.weight)
        let avg = weights.reduce(0, +) / Double(weights.count)
        let minW = weights.min() ?? 0
        let maxW = weights.max() ?? 0

        return HStack(spacing: 0) {
            summaryCell(label: "최저", value: String(format: "%.1f", minW), color: .blue)
            Divider().background(Color.white.opacity(0.1)).frame(height: 36)
            summaryCell(label: "평균", value: String(format: "%.1f", avg), color: .gray)
            Divider().background(Color.white.opacity(0.1)).frame(height: 36)
            summaryCell(label: "최고", value: String(format: "%.1f", maxW), color: .orange)
        }
        .padding(.vertical, 12)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func summaryCell(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.gray)
            Text(value)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundColor(color)
            Text("kg")
                .font(.caption2)
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Day Detail

    private func dayDetailSection(day: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(day)일 측정 기록")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                Spacer()
                Text("\(selectedDayReadings.count)건")
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            VStack(spacing: 8) {
                ForEach(selectedDayReadings) { reading in
                    DayReadingRow(
                        reading: reading,
                        people: bluetooth.people,
                        onAssign: { person in
                            bluetooth.assign(reading: reading, to: person)
                        },
                        onDelete: {
                            bluetooth.deleteReading(reading)
                        }
                    )
                }
            }
        }
    }

    private func changeMonth(_ value: Int) {
        displayMonth = calendar.date(byAdding: .month, value: value, to: displayMonth) ?? displayMonth
    }
}

// MARK: - Day Reading Row

struct DayReadingRow: View {
    let reading: WeightReading
    let people: [Person]
    let onAssign: (Person) -> Void
    let onDelete: () -> Void

    private var assignedPerson: Person? {
        guard let pid = reading.personId else { return nil }
        return people.first { $0.id == pid }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(reading.formattedWeight + " kg")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                    if assignedPerson == nil {
                        Text("해당 몸무게를 배정해주세요")
                            .font(.caption2)
                            .foregroundColor(.orange.opacity(0.8))
                    }
                }
                Spacer()
                Text(timeString(reading.timestamp))
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            if let person = assignedPerson {
                HStack(spacing: 6) {
                    Circle()
                        .fill(person.color)
                        .frame(width: 8, height: 8)
                    Text(person.name)
                        .font(.caption)
                        .foregroundColor(person.color)
                }
            } else {
                if !people.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(people) { person in
                                Button(action: { onAssign(person) }) {
                                    Text(person.name)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(person.color.opacity(0.25))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16)
                                                .stroke(person.color.opacity(0.5), lineWidth: 1)
                                        )
                                        .clipShape(RoundedRectangle(cornerRadius: 16))
                                }
                            }

                            Button(action: onDelete) {
                                HStack(spacing: 4) {
                                    Image(systemName: "trash")
                                        .font(.system(size: 11))
                                    Text("기록 삭제")
                                        .font(.system(size: 12, weight: .medium))
                                }
                                .foregroundColor(.red.opacity(0.7))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.red.opacity(0.08))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.red.opacity(0.25), lineWidth: 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        }
                    }
                } else {
                    Text("사람 탭에서 먼저 사람을 등록해주세요")
                        .font(.caption2)
                        .foregroundColor(.gray.opacity(0.5))
                }
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.timeStyle = .short
        f.locale = Locale(identifier: "ko_KR")
        return f.string(from: date)
    }
}
