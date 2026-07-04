import SwiftUI

struct AssignmentView: View {
    @ObservedObject var bluetooth: BluetoothManager
    let people: [Person]
    var showAll: Bool = false
    let onDone: () -> Void

    private let calendar = Calendar.current

    // 기본: 오늘과 어제의 미배정 기록만 표시. showAll이면 전체 미배정 기록 표시
    private var unassigned: [WeightReading] {
        guard !showAll else {
            return bluetooth.history.filter { $0.personId == nil }
        }
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        return bluetooth.history.filter {
            $0.personId == nil && $0.timestamp >= yesterday
        }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                header

                noticeBox
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)

                if unassigned.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(unassigned) { reading in
                                UnassignedRow(
                                    reading: reading,
                                    people: people,
                                    onAssign: { person in
                                        bluetooth.assign(reading: reading, to: person)
                                    },
                                    onDelete: {
                                        bluetooth.deleteReading(reading)
                                    }
                                )
                            }
                        }
                        .padding(16)
                    }
                }

                doneButton
                    .padding(16)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text("미배정 체중 기록")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text("측정된 체중을 사람에게 배정해주세요")
                .font(.caption)
                .foregroundColor(.gray)
        }
        .padding(.vertical, 20)
    }

    private var noticeBox: some View {
        HStack(spacing: 10) {
            Image(systemName: "info.circle")
                .foregroundColor(.orange)
                .font(.system(size: 14))
            Text(showAll
                 ? "미배정 기록 전체가 표시됩니다."
                 : "오늘과 전날 기록만 표시됩니다. 이틀이 지난 미배정 기록은 '사람' 탭에서 확인할 수 있습니다.")
                .font(.system(size: 12))
                .foregroundColor(.gray)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(Color.orange.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var emptyState: some View {
        Spacer()
            .overlay(
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 40))
                        .foregroundColor(.green.opacity(0.6))
                    Text("배정할 기록이 없습니다")
                        .font(.headline)
                        .foregroundColor(.gray)
                }
            )
    }

    private var doneButton: some View {
        Button(action: onDone) {
            Text("완료")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }
}

struct UnassignedRow: View {
    let reading: WeightReading
    let people: [Person]
    let onAssign: (Person) -> Void
    let onDelete: () -> Void

    @State private var assigned = false

    private var dayLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(reading.timestamp) {
            return "오늘"
        } else if calendar.isDateInYesterday(reading.timestamp) {
            return "전날"
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "M월 d일"
        formatter.locale = Locale(identifier: "ko_KR")
        return formatter.string(from: reading.timestamp)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(reading.formattedWeight + " kg")
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                            .foregroundColor(assigned ? .gray : .white)
                        if !dayLabel.isEmpty {
                            Text(dayLabel)
                                .font(.caption2)
                                .foregroundColor(dayLabel == "오늘" ? .blue : .orange)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background((dayLabel == "오늘" ? Color.blue : Color.orange).opacity(0.15))
                                .clipShape(Capsule())
                        }
                    }
                    Text(timeString(reading.timestamp))
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                Spacer()
                if assigned {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.title2)
                }
            }

            if !assigned {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(people) { person in
                            Button(action: {
                                withAnimation(.spring(response: 0.3)) {
                                    assigned = true
                                    onAssign(person)
                                }
                            }) {
                                Text(person.name)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(person.color.opacity(0.3))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(person.color.opacity(0.6), lineWidth: 1)
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 20))
                            }
                        }

                        Button(action: {
                            withAnimation(.spring(response: 0.3)) {
                                assigned = true
                                onDelete()
                            }
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "trash")
                                    .font(.system(size: 12))
                                Text("기록 삭제")
                                    .font(.system(size: 14, weight: .medium))
                            }
                            .foregroundColor(.red.opacity(0.7))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.red.opacity(0.08))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color.red.opacity(0.25), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "M월 d일 HH:mm"
        f.locale = Locale(identifier: "ko_KR")
        return f.string(from: date)
    }
}
