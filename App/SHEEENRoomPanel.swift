import SwiftUI

struct SHEEENRoomPanel: View {
    let isArabic: Bool
    @State private var demoCount = 0
    @State private var roomLabel = ""

    private var red: Color { Color(red: 0.78, green: 0.08, blue: 0.16) }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    Text("☦")
                        .font(.system(size: 48, weight: .bold))
                        .foregroundStyle(red)
                    Text("SHEEEN MODULE")
                        .font(.title2.bold())
                        .tracking(2)
                        .foregroundStyle(.white)
                    Text(isArabic ? "لوحة غرفة تجريبية مستقلة" : "Standalone room interface demo")
                        .font(.subheadline)
                        .foregroundStyle(.gray)
                    HStack(spacing: 12) {
                        statusCard(isArabic ? "حالة الوحدة" : "Module", isArabic ? "تجريبية" : "Demo", "square.stack.3d.up")
                        statusCard(isArabic ? "الاتصال" : "Connection", isArabic ? "غير مربوط" : "Not linked", "link")
                    }
                    VStack(spacing: 12) {
                        Text(isArabic ? "عداد التفاعل المحلي" : "Local interaction counter")
                            .foregroundStyle(.gray)
                        Text("\(demoCount)")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .accessibilityIdentifier("sheeen_demo_count")
                        HStack {
                            Button {
                                demoCount += 1
                            } label: {
                                Label(isArabic ? "زيادة" : "Add", systemImage: "plus")
                                    .frame(maxWidth: .infinity)
                            }
                            .accessibilityIdentifier("sheeen_counter_add")
                            Button {
                                demoCount = 0
                            } label: {
                                Label(isArabic ? "تصفير" : "Reset", systemImage: "arrow.counterclockwise")
                                    .frame(maxWidth: .infinity)
                            }
                            .accessibilityIdentifier("sheeen_counter_reset")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(red)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    VStack(alignment: .leading, spacing: 8) {
                        Text(isArabic ? "ملاحظات الغرفة" : "Room notes")
                            .font(.headline)
                            .foregroundStyle(.white)
                        TextField(isArabic ? "اكتب ملاحظة محلية" : "Enter a local note", text: $roomLabel, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .accessibilityIdentifier("sheeen_room_note")
                    }
                    .padding()
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    Text(isArabic
                         ? "هذه واجهة مستقلة للعرض والاختبار فقط. لا تتصل بـ Yalla Ludo ولا تتحكم بالمايك أو اللعب."
                         : "Standalone preview only. It does not connect to Yalla Ludo or control voice/chat/gameplay.")
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.gray)
                        .padding(.horizontal)
                }
                .padding()
            }
        }
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
    }

    private func statusCard(_ title: String, _ value: String, _ symbol: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: symbol).foregroundStyle(red)
            Text(title).font(.caption).foregroundStyle(.gray)
            Text(value).font(.subheadline.bold()).foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
