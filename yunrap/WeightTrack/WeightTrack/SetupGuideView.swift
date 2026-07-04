import SwiftUI

struct SetupGuideView: View {
    let onFinish: () -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: 28) {
                    VStack(spacing: 10) {
                        Image(systemName: "scalemass.fill")
                            .font(.system(size: 44))
                            .foregroundColor(.white)
                        Text("샤오미 체중계 시작하기")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("앱과 별도로 iOS 설정에서 페어링할 필요는 없어요\n블루투스만 켜져 있으면 자동으로 인식됩니다")
                            .font(.caption)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                    }

                    VStack(spacing: 14) {
                        guideStep(number: 1, icon: "bluetooth",
                                  title: "블루투스 켜기",
                                  description: "아이폰 설정에서 블루투스를 켜주세요")
                        guideStep(number: 2, icon: "shoeprints.fill",
                                  title: "체중계에 올라서기",
                                  description: "맨발로 체중계 위에 올라서면 파란 링과 함께 숫자가 표시돼요")
                        guideStep(number: 3, icon: "hourglass",
                                  title: "잠시 가만히 있기",
                                  description: "숫자가 흔들리는 동안은 움직이지 말고 기다려주세요")
                        guideStep(number: 4, icon: "checkmark.seal.fill",
                                  title: "확정되면 내려오기",
                                  description: "링이 초록색으로 바뀌고 '확정' 배지가 뜨면 자동 저장돼요")
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 24)

                Spacer()

                Button(action: onFinish) {
                    Text("시작하기")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func guideStep(number: Int, icon: String, title: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.1))
                    .frame(width: 32, height: 32)
                Text("\(number)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Image(systemName: icon)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.7))
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                }
                Text(description)
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
    }
}

#Preview {
    SetupGuideView(onFinish: {})
}
