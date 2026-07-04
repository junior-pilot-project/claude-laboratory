import SwiftUI
import Charts

enum TrendPeriod: String, CaseIterable, Identifiable, Hashable {
    case daily = "일간"
    case monthly = "월간"
    case yearly = "년간"

    var id: String { rawValue }
}

enum DailySubMode: String, CaseIterable, Identifiable, Hashable {
    case hourly = "시간별"
    case byDay = "일자별"

    var id: String { rawValue }
}

struct TrendPoint: Identifiable {
    let id = UUID()
    let date: Date
    let weight: Double
}

struct MonthlyView: View {
    @ObservedObject var bluetooth: BluetoothManager
    @State private var displayMonth: Date = Date()
    @State private var selectedDay: Int? = nil
    @State private var selectedPerson: Person? = nil
    @State private var trendPeriod: TrendPeriod = .daily
    @State private var dailySubMode: DailySubMode = .hourly
    @State private var chartZoom: CGFloat = 1.0
    @State private var lastChartZoom: CGFloat = 1.0

    private let calendar = Calendar.current

    // 하루에 여러 개 측정값 모두 보관 (선택된 사람 기준 필터)
    private var allMonthReadings: [Int: [WeightReading]] {
        let comps = calendar.dateComponents([.year, .month], from: displayMonth)
        var result: [Int: [WeightReading]] = [:]
        for reading in bluetooth.history {
            if let person = selectedPerson, reading.personId != person.id { continue }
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

    // 여태껏 측정한 전체 기록 (월 구분 없이, 선택된 사람 기준 필터), 최신순
    private var allTimeReadings: [WeightReading] {
        let filtered: [WeightReading]
        if let person = selectedPerson {
            filtered = bluetooth.history.filter { $0.personId == person.id }
        } else {
            filtered = bluetooth.history
        }
        return filtered.sorted { $0.timestamp > $1.timestamp }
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

                    if bluetooth.people.count > 1 {
                        personFilterBar
                            .padding(.top, 10)
                            .padding(.bottom, 2)
                    }

                    weekdayHeader
                        .padding(.top, 12)
                        .padding(.bottom, 8)

                    calendarGrid

                    if !monthReadings.isEmpty {
                        monthTrendChart
                            .padding(.top, 16)
                            .padding(.horizontal, 16)
                    } else {
                        emptyMonthState
                            .padding(.top, 20)
                            .padding(.horizontal, 16)
                    }

                    // 선택한 날 리스트 (없으면 전체/사람 필터 기준 전체 기록 리스트)
                    if let day = selectedDay, !selectedDayReadings.isEmpty {
                        dayDetailSection(day: day)
                            .padding(.top, 20)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 20)
                    } else if !allTimeReadings.isEmpty {
                        allHistorySection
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
        .onChange(of: selectedPerson) { _ in
            selectedDay = nil
        }
    }

    // MARK: - Person Filter Bar

    private var personFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(label: "전체", color: .white, isSelected: selectedPerson == nil) {
                    selectedPerson = nil
                }
                ForEach(bluetooth.people) { person in
                    filterChip(label: person.name, color: person.color, isSelected: selectedPerson?.id == person.id) {
                        selectedPerson = person
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func filterChip(label: String, color: Color, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                .foregroundColor(isSelected ? .black : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isSelected ? color : color.opacity(0.18))
                .clipShape(Capsule())
        }
    }

    private var calendarCellColor: Color {
        selectedPerson?.color ?? .green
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
        let cellColor = calendarCellColor
        return VStack(spacing: 3) {
            Text("\(day)")
                .font(.system(size: 13, weight: isToday || isSelected ? .bold : reading != nil ? .semibold : .regular))
                .foregroundColor(isSelected ? .black : isToday ? .blue : reading != nil ? .white : .gray.opacity(0.4))

            if let reading = reading {
                Text(reading.formattedWeight)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundColor(isSelected ? .black.opacity(0.7) : cellColor)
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
                    reading != nil ? cellColor.opacity(0.15) :
                    Color.white.opacity(0.03)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(isToday && !isSelected ? Color.blue.opacity(0.5) : Color.clear, lineWidth: 1)
                )
        )
    }

    private var emptyMonthState: some View {
        VStack(spacing: 8) {
            Image(systemName: "scalemass")
                .font(.system(size: 32))
                .foregroundColor(.gray.opacity(0.4))
            Text("아직 하나도 기록되지 않았어요")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    // MARK: - Month Trend Chart

    // 기간(일간/월간/년간)에 맞춰 한 사람의 표시용 포인트를 계산
    private func trendPoints(for person: Person) -> [TrendPoint] {
        switch trendPeriod {
        case .daily:
            if dailySubMode == .hourly {
                guard let day = selectedDay ?? (isCurrentMonth ? todayDay : nil) else { return [] }
                let readings = (allMonthReadings[day] ?? []).filter { $0.personId == person.id }
                return readings
                    .sorted { $0.timestamp < $1.timestamp }
                    .map { TrendPoint(date: $0.timestamp, weight: $0.weight) }
            } else {
                // 이번 달 1~31일, 일별 평균 체중
                let comps = calendar.dateComponents([.year, .month], from: displayMonth)
                var byDay: [Int: [Double]] = [:]
                for reading in bluetooth.history where reading.personId == person.id {
                    let c = calendar.dateComponents([.year, .month, .day], from: reading.timestamp)
                    guard c.year == comps.year, c.month == comps.month, let day = c.day else { continue }
                    byDay[day, default: []].append(reading.weight)
                }
                return byDay.keys.sorted().compactMap { day in
                    guard let weights = byDay[day], !weights.isEmpty else { return nil }
                    var dayComps = comps
                    dayComps.day = day
                    guard let date = calendar.date(from: dayComps) else { return nil }
                    return TrendPoint(date: date, weight: weights.reduce(0, +) / Double(weights.count))
                }
            }

        case .monthly:
            // 이번 달이 속한 해의 1~12월, 월별 평균 체중
            let year = calendar.component(.year, from: displayMonth)
            var byMonth: [Int: [Double]] = [:]
            for reading in bluetooth.history where reading.personId == person.id {
                let c = calendar.dateComponents([.year, .month], from: reading.timestamp)
                guard c.year == year, let month = c.month else { continue }
                byMonth[month, default: []].append(reading.weight)
            }
            return byMonth.keys.sorted().compactMap { month in
                guard let weights = byMonth[month], !weights.isEmpty else { return nil }
                guard let date = calendar.date(from: DateComponents(year: year, month: month, day: 1)) else { return nil }
                return TrendPoint(date: date, weight: weights.reduce(0, +) / Double(weights.count))
            }

        case .yearly:
            // 기록이 있는 모든 해, 해별 평균 체중
            var byYear: [Int: [Double]] = [:]
            for reading in bluetooth.history where reading.personId == person.id {
                let year = calendar.component(.year, from: reading.timestamp)
                byYear[year, default: []].append(reading.weight)
            }
            return byYear.keys.sorted().compactMap { year in
                guard let weights = byYear[year], !weights.isEmpty else { return nil }
                guard let date = calendar.date(from: DateComponents(year: year, month: 1, day: 1)) else { return nil }
                return TrendPoint(date: date, weight: weights.reduce(0, +) / Double(weights.count))
            }
        }
    }

    // 전체 보기면 사람별로 선을 나눠 그리고, 특정 사람 필터 중이면 그 사람 하나만
    private var trendSeries: [(person: Person, points: [TrendPoint])] {
        let peopleToShow = selectedPerson.map { [$0] } ?? bluetooth.people
        return peopleToShow.compactMap { person in
            let points = trendPoints(for: person)
            return points.isEmpty ? nil : (person, points)
        }
    }

    private var trendXDomain: ClosedRange<Date> {
        switch trendPeriod {
        case .daily:
            if dailySubMode == .hourly {
                let day = selectedDay ?? (isCurrentMonth ? todayDay : 1)
                var comps = calendar.dateComponents([.year, .month], from: displayMonth)
                comps.day = day
                let start = calendar.date(from: comps) ?? calendar.startOfDay(for: Date())
                let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start
                return start...end
            } else {
                var comps = calendar.dateComponents([.year, .month], from: displayMonth)
                comps.day = 1
                let start = calendar.date(from: comps) ?? displayMonth
                let end = calendar.date(byAdding: .month, value: 1, to: start) ?? start
                return start...end
            }

        case .monthly:
            // 이번 달이 속한 해의 1월~12월 전체
            let year = calendar.component(.year, from: displayMonth)
            let start = calendar.date(from: DateComponents(year: year, month: 1, day: 1)) ?? displayMonth
            let end = calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1)) ?? start
            return start...end

        case .yearly:
            // 기록이 있는 가장 이른 해 ~ 가장 늦은 해
            // 최근 5년 단위 (예: 올해가 26년이면 21년~26년)
            let currentYear = calendar.component(.year, from: Date())
            let minYear = currentYear - 5
            let start = calendar.date(from: DateComponents(year: minYear, month: 1, day: 1)) ?? displayMonth
            let end = calendar.date(from: DateComponents(year: currentYear + 1, month: 1, day: 1)) ?? start
            return start...end
        }
    }

    private func trendYDomain(_ points: [TrendPoint]) -> ClosedRange<Double> {
        let weights = points.map(\.weight)
        guard let minW = weights.min(), let maxW = weights.max() else { return 0...1 }
        let padding = max((maxW - minW) * 0.25, 1.0)
        return (minW - padding)...(maxW + padding)
    }

    private var monthTrendChart: some View {
        let series = trendSeries
        let allPoints = series.flatMap { $0.points }
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(selectedPerson.map { "\($0.name) 체중 변화 추이" } ?? "체중 변화 추이")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.gray)
                Spacer()
                Picker("", selection: $trendPeriod) {
                    ForEach(TrendPeriod.allCases) { period in
                        Text(period.rawValue).tag(period)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 170)
            }

            if trendPeriod == .daily {
                Picker("", selection: $dailySubMode) {
                    ForEach(DailySubMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 140)
            }

            if selectedPerson == nil && series.count > 1 {
                trendLegend(series: series)
            }

            if allPoints.isEmpty {
                Text("해당 기간에 기록이 없어요")
                    .font(.caption)
                    .foregroundColor(.gray)
                    .frame(maxWidth: .infinity)
                    .frame(height: 180)
            } else {
                GeometryReader { geo in
                    ScrollView(.horizontal, showsIndicators: chartZoom > 1) {
                        Chart {
                            ForEach(series, id: \.person.id) { item in
                                ForEach(Array(item.points.enumerated()), id: \.element.id) { index, point in
                                    LineMark(
                                        x: .value("시간", point.date),
                                        y: .value("몸무게", point.weight),
                                        series: .value("사람", item.person.id.uuidString)
                                    )
                                    .foregroundStyle(item.person.color)
                                    .interpolationMethod(.linear)

                                    PointMark(
                                        x: .value("시간", point.date),
                                        y: .value("몸무게", point.weight)
                                    )
                                    .foregroundStyle(item.person.color)
                                    .symbolSize(20)
                                    .annotation(position: .top) {
                                        pointLabel(
                                            weight: point.weight,
                                            previousWeight: index > 0 ? item.points[index - 1].weight : nil
                                        )
                                    }
                                }
                            }
                        }
                        .chartXScale(domain: trendXDomain)
                        .chartXAxis { trendXAxisMarks }
                        .chartYAxis {
                            AxisMarks { _ in
                                AxisGridLine()
                                AxisValueLabel()
                                    .font(.system(size: min(11 * chartZoom, 22)))
                            }
                        }
                        .chartYScale(domain: trendYDomain(allPoints))
                        .frame(width: geo.size.width * chartZoom, height: geo.size.height)
                    }
                }
                .frame(height: 180)
                .contentShape(Rectangle())
                .simultaneousGesture(
                    MagnificationGesture()
                        .onChanged { value in
                            chartZoom = min(max(lastChartZoom * value, 1.0), 3.0)
                        }
                        .onEnded { _ in
                            lastChartZoom = chartZoom
                        }
                )
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .onChange(of: trendPeriod) { _ in resetChartZoom() }
        .onChange(of: dailySubMode) { _ in resetChartZoom() }
        .onChange(of: selectedPerson) { _ in resetChartZoom() }
    }

    private func resetChartZoom() {
        chartZoom = 1.0
        lastChartZoom = 1.0
    }

    @AxisContentBuilder
    private var trendXAxisMarks: some AxisContent {
        let labelSize = min(7 * chartZoom, 16)
        if trendPeriod == .daily && dailySubMode == .hourly {
            AxisMarks(values: .stride(by: .hour, count: 1)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.hour(.defaultDigits(amPM: .omitted)))
                    .font(.system(size: labelSize))
            }
        } else if trendPeriod == .daily && dailySubMode == .byDay {
            AxisMarks(values: .stride(by: .day, count: 1)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.day())
                    .font(.system(size: labelSize))
            }
        } else if trendPeriod == .monthly {
            AxisMarks(values: .stride(by: .month, count: 1)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.month().locale(Locale(identifier: "ko_KR")))
                    .font(.system(size: labelSize))
            }
        } else {
            AxisMarks(values: .stride(by: .year, count: 1)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.year().locale(Locale(identifier: "ko_KR")))
                    .font(.system(size: labelSize))
            }
        }
    }

    private func trendLegend(series: [(person: Person, points: [TrendPoint])]) -> some View {
        HStack(spacing: 12) {
            ForEach(series, id: \.person.id) { item in
                HStack(spacing: 4) {
                    Circle()
                        .fill(item.person.color)
                        .frame(width: 8, height: 8)
                    Text(item.person.name)
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
            }
        }
    }

    private func pointLabel(weight: Double, previousWeight: Double?) -> some View {
        let weightSize = min(9 * chartZoom, 20)
        let diffSize = min(8 * chartZoom, 18)
        return HStack(spacing: 3) {
            Text(String(format: "%.1f", weight))
                .font(.system(size: weightSize, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.85))

            if let previousWeight = previousWeight {
                let diff = weight - previousWeight
                if abs(diff) >= 0.05 {
                    Text(String(format: "(%+.1fkg)", diff))
                        .font(.system(size: diffSize, weight: .bold))
                        .foregroundColor(diff > 0 ? .red : .blue)
                }
            }
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 2)
        .background(Color.black.opacity(0.55))
        .clipShape(Capsule())
        .fixedSize()
    }

    // MARK: - All-Time History

    private var allHistorySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(selectedPerson.map { "\($0.name) 전체측정기록" } ?? "전체 측정 기록")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                Spacer()
                Text("\(allTimeReadings.count)건")
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            ScrollView {
                VStack(spacing: 8) {
                    ForEach(allTimeReadings) { reading in
                        DayReadingRow(
                            reading: reading,
                            people: bluetooth.people,
                            showDate: true,
                            compactDelete: true,
                            onAssign: { person in
                                bluetooth.assign(reading: reading, to: person)
                            },
                            onDelete: {
                                bluetooth.deleteReading(reading)
                            }
                        )
                    }
                }
                .padding(10)
            }
            .frame(height: 340)
            .background(Color.white.opacity(0.03))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    // MARK: - Day Detail

    private func dayDetailSection(day: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(selectedPerson.map { "\($0.name) \(day)일 측정 기록" } ?? "\(day)일 측정 기록")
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
                        compactDelete: true,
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
    var showDate: Bool = false
    var compactDelete: Bool = false
    let onAssign: (Person) -> Void
    let onDelete: () -> Void

    @State private var showDeleteConfirm = false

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
                VStack(alignment: .trailing, spacing: 4) {
                    Text(showDate ? dateTimeString(reading.timestamp) : timeString(reading.timestamp))
                        .font(.caption)
                        .foregroundColor(.gray)
                    if compactDelete {
                        Button(action: { showDeleteConfirm = true }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 13))
                                .foregroundColor(.red.opacity(0.55))
                        }
                    }
                }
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

                            Button(action: { showDeleteConfirm = true }) {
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
        .confirmationDialog("이 기록을 삭제할까요?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("삭제", role: .destructive) { onDelete() }
            Button("취소", role: .cancel) {}
        }
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.timeStyle = .short
        f.locale = Locale(identifier: "ko_KR")
        return f.string(from: date)
    }

    private func dateTimeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "M월 d일 HH:mm"
        f.locale = Locale(identifier: "ko_KR")
        return f.string(from: date)
    }
}
