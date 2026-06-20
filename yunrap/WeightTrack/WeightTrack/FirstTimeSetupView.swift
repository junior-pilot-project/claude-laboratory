import SwiftUI

struct FirstTimeSetupView: View {
    let reading: WeightReading
    let onRegister: (Person) -> Void

    @State private var name = ""
    @State private var selectedColor = "blue"

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: 28) {
                    // 측정값 표시
                    VStack(spacing: 4) {
                        Text(reading.formattedWeight)
                            .font(.system(size: 72, weight: .ultraLight, design: .rounded))
                            .foregroundColor(.white)
                        Text("kg")
                            .font(.system(size: 22, weight: .light))
                            .foregroundColor(.gray)
                    }

                    VStack(spacing: 8) {
                        Text("첫 측정을 완료했어요!")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("이름을 입력하면 내 기록으로 저장됩니다\n다음부터는 자동으로 누적됩니다")
                            .font(.caption)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }

                    // 이름 입력
                    TextField("이름 입력", text: $name)
                        .font(.system(size: 18))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(14)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal, 32)

                    // 색상 선택
                    HStack(spacing: 14) {
                        ForEach(Person.colorOptions, id: \.self) { colorName in
                            let p = Person(name: "", colorName: colorName)
                            Circle()
                                .fill(p.color)
                                .frame(width: 38, height: 38)
                                .overlay(
                                    Circle()
                                        .stroke(Color.white, lineWidth: selectedColor == colorName ? 2.5 : 0)
                                )
                                .scaleEffect(selectedColor == colorName ? 1.15 : 1.0)
                                .animation(.spring(response: 0.2), value: selectedColor)
                                .onTapGesture { selectedColor = colorName }
                        }
                    }

                    // 등록 버튼
                    Button(action: {
                        let trimmed = name.trimmingCharacters(in: .whitespaces)
                        guard !trimmed.isEmpty else { return }
                        let person = Person(name: trimmed, colorName: selectedColor)
                        onRegister(person)
                    }) {
                        Text("등록하고 기록하기")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(name.trimmingCharacters(in: .whitespaces).isEmpty ? Color.gray : Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                    .padding(.horizontal, 32)
                }

                Spacer()
            }
        }
        .preferredColorScheme(.dark)
    }
}
