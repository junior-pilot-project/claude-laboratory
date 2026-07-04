import SwiftUI

struct PeopleSettingsView: View {
    @ObservedObject var bluetooth: BluetoothManager
    @State private var showAddSheet = false
    @State private var showOldAssignment = false
    @State private var newName = ""
    @State private var selectedColor = "blue"

    private var oldUnassignedCount: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        return bluetooth.history.filter { $0.personId == nil && $0.timestamp < yesterday }.count
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                header

                if oldUnassignedCount > 0 {
                    oldUnassignedBanner
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                }

                if bluetooth.people.isEmpty {
                    emptyState
                } else {
                    peopleList
                }

                addButton
                    .padding(16)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showAddSheet) {
            addPersonSheet
        }
        .sheet(isPresented: $showOldAssignment) {
            AssignmentView(bluetooth: bluetooth, people: bluetooth.people, showAll: true) {
                showOldAssignment = false
            }
        }
    }

    private var oldUnassignedBanner: some View {
        Button(action: { showOldAssignment = true }) {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundColor(.orange)
                Text("오래된 미배정 기록 \(oldUnassignedCount)건")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
            }
            .padding(14)
            .background(Color.orange.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var header: some View {
        VStack(spacing: 16) {
            Text("사람 관리")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            VStack(spacing: 0) {
                guideRow(icon: "scalemass", text: "체중계에 올라가면 측정값이 자동으로 누적됩니다")
                Divider().background(Color.white.opacity(0.08))
                guideRow(icon: "person.badge.plus", text: "아래에서 함께 사용하는 사람을 미리 등록해두세요")
                Divider().background(Color.white.opacity(0.08))
                guideRow(icon: "checkmark.circle", text: "앱을 열면 누적된 체중을 사람에게 배정할 수 있습니다")
            }
            .background(Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal, 16)
        }
        .padding(.top, 20)
        .padding(.bottom, 12)
    }

    private func guideRow(icon: String, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundColor(.blue)
                .frame(width: 24)
            Text(text)
                .font(.system(size: 13))
                .foregroundColor(.gray)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var emptyState: some View {
        Spacer()
            .overlay(
                VStack(spacing: 8) {
                    Text("등록된 사람이 없습니다")
                        .font(.headline)
                        .foregroundColor(.gray)
                    Text("아래 버튼으로 추가해주세요")
                        .font(.caption)
                        .foregroundColor(.gray.opacity(0.6))
                }
            )
    }

    private var peopleList: some View {
        List {
            ForEach(bluetooth.people) { person in
                HStack(spacing: 12) {
                    Circle()
                        .fill(person.color)
                        .frame(width: 12, height: 12)
                    Text(person.name)
                        .foregroundColor(.white)
                    Spacer()
                    let count = bluetooth.history.filter { $0.personId == person.id }.count
                    Text("\(count)회")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .listRowBackground(Color.white.opacity(0.05))
            }
            .onDelete { offsets in
                bluetooth.deletePerson(at: offsets)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private var addButton: some View {
        Button(action: { showAddSheet = true }) {
            HStack {
                Image(systemName: "plus")
                Text("사람 추가")
            }
            .font(.system(size: 17, weight: .semibold))
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private var addPersonSheet: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 24) {
                Text("사람 추가")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.top, 24)

                TextField("이름", text: $newName)
                    .font(.system(size: 17))
                    .foregroundColor(.white)
                    .padding(14)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .padding(.horizontal, 20)

                VStack(alignment: .leading, spacing: 10) {
                    Text("색상")
                        .font(.caption)
                        .foregroundColor(.gray)
                        .padding(.leading, 20)

                    HStack(spacing: 12) {
                        ForEach(Person.colorOptions, id: \.self) { colorName in
                            let person = Person(name: "", colorName: colorName)
                            Circle()
                                .fill(person.color)
                                .frame(width: 36, height: 36)
                                .overlay(
                                    Circle()
                                        .stroke(Color.white, lineWidth: selectedColor == colorName ? 2 : 0)
                                )
                                .onTapGesture { selectedColor = colorName }
                        }
                    }
                    .padding(.horizontal, 20)
                }

                Spacer()

                Button(action: {
                    guard !newName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                    bluetooth.addPerson(Person(name: newName.trimmingCharacters(in: .whitespaces), colorName: selectedColor))
                    newName = ""
                    selectedColor = "blue"
                    showAddSheet = false
                }) {
                    Text("추가")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(newName.isEmpty ? Color.gray : Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(newName.isEmpty)
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
        }
        .preferredColorScheme(.dark)
    }
}
