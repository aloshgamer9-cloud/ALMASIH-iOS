import SwiftUI

@main
struct ALMASIHApp: App {
    @State private var showWelcome = true

    var body: some Scene {
        WindowGroup {
            Group {
                if showWelcome {
                    DeveloperWelcomeView {
                        showWelcome = false
                    }
                } else {
                    ContentView()
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}

private struct DeveloperWelcomeView: View {
    let onContinue: () -> Void

    @AppStorage("appLanguage") private var appLanguage = "ar"

    private let green = Color(red: 0.12, green: 0.88, blue: 0.42)

    private var isArabic: Bool {
        appLanguage == "ar"
    }

    private let instagramURL = URL(string: "https://www.instagram.com/0de.z?bqrl=enJoaDE5ajUzanV4&utm_source=qr")!
    private let telegramURL = URL(string: "https://t.me/zye0p")!
    private let whatsappURL = URL(string: "https://wa.me/qr/5AQDPSPOKSV2K1?s=p")!

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.015, green: 0.07, blue: 0.045),
                    Color.black,
                    Color(red: 0.015, green: 0.12, blue: 0.065)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(green.opacity(0.16))
                .frame(width: 260, height: 260)
                .blur(radius: 75)
                .offset(x: 130, y: -300)

            VStack(spacing: 0) {
                Spacer(minLength: 24)

                ZStack {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(Color.white.opacity(0.06))
                        .frame(width: 92, height: 92)
                        .overlay {
                            RoundedRectangle(cornerRadius: 28)
                                .stroke(green.opacity(0.65), lineWidth: 1)
                        }

                    Text("☦︎")
                        .font(.system(size: 53, weight: .medium))
                        .foregroundStyle(green)
                }

                Text("ALMASIH")
                    .font(.system(size: 29, weight: .black, design: .rounded))
                    .tracking(5)
                    .foregroundStyle(.white)
                    .padding(.top, 20)

                Text(isArabic ? "المطور علي قاسم (Sheen)" : "DEVELOPER ALI QASIM (SHEEN)")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(green)
                    .multilineTextAlignment(.center)
                    .padding(.top, 9)
                    .accessibilityIdentifier("welcome_developer_name")

                Text(isArabic ? "يسعدني تواصلك معي" : "CONNECT WITH THE DEVELOPER")
                    .font(.system(size: 11, weight: .medium))
                    .tracking(1.4)
                    .foregroundStyle(.gray)
                    .padding(.top, 9)

                VStack(spacing: 12) {
                    contactLink(
                        title: "Instagram",
                        subtitle: "@0de.z",
                        icon: "camera",
                        tint: Color(red: 0.94, green: 0.36, blue: 0.58),
                        url: instagramURL,
                        identifier: "welcome_instagram"
                    )

                    contactLink(
                        title: "Telegram",
                        subtitle: "@zye0p",
                        icon: "paperplane.fill",
                        tint: Color(red: 0.22, green: 0.66, blue: 0.91),
                        url: telegramURL,
                        identifier: "welcome_telegram"
                    )

                    contactLink(
                        title: "WhatsApp",
                        subtitle: isArabic ? "تواصل عبر واتساب" : "Message on WhatsApp",
                        icon: "message.fill",
                        tint: Color(red: 0.20, green: 0.78, blue: 0.43),
                        url: whatsappURL,
                        identifier: "welcome_whatsapp"
                    )
                }
                .padding(.top, 30)

                Spacer(minLength: 28)

                Button(action: onContinue) {
                    HStack(spacing: 10) {
                        Text(isArabic ? "متابعة إلى التطبيق" : "CONTINUE TO APP")
                        Image(systemName: isArabic ? "arrow.left" : "arrow.right")
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(
                        LinearGradient(
                            colors: [green, Color(red: 0.06, green: 0.66, blue: 0.30)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("welcome_continue")

                Text(isArabic ? "منصة ALMASIH • إصدار 1.1.0" : "ALMASIH PLATFORM • VERSION 1.1.0")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.gray)
                    .padding(.top, 18)
                    .padding(.bottom, 14)
            }
            .padding(.horizontal, 25)
        }
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
    }

    private func contactLink(
        title: String,
        subtitle: String,
        icon: String,
        tint: Color,
        url: URL,
        identifier: String
    ) -> some View {
        Link(destination: url) {
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 13)
                    .fill(tint.opacity(0.15))
                    .frame(width: 46, height: 46)
                    .overlay {
                        Image(systemName: icon)
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(tint)
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)

                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(.gray)
                }

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(tint)
            }
            .padding(13)
            .background(Color.white.opacity(0.055))
            .clipShape(RoundedRectangle(cornerRadius: 17))
            .overlay {
                RoundedRectangle(cornerRadius: 17)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}
