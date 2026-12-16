import SwiftUI

struct HomeDashboardView: View {
    let isArabic: Bool
    let openStore: (String) -> Void

    private let gold = Color(red: 0.78, green: 0.62, blue: 0.30)
    private let panel = Color(red: 0.075, green: 0.067, blue: 0.052)

    private var categories: [(String, String, String, String)] {
        isArabic ? [
            ("bubble.left.and.bubble.right.fill", "التواصل الاجتماعي", "تطبيقات المحادثة والتواصل", "social"),
            ("play.rectangle.fill", "الترفيه والوسائط", "الفيديو والموسيقى والمشاهدة", "entertainment"),
            ("gamecontroller.fill", "الألعاب", "اكتشف تطبيقات الألعاب", "games"),
            ("wrench.and.screwdriver.fill", "الأدوات", "أدوات وخدمات مفيدة", "tools"),
            ("square.grid.2x2.fill", "تطبيقات متنوعة", "تطبيقات من تصنيفات أخرى", "other")
        ] : [
            ("bubble.left.and.bubble.right.fill", "Social", "Messaging and social apps", "social"),
            ("play.rectangle.fill", "Entertainment", "Video, music and media", "entertainment"),
            ("gamecontroller.fill", "Games", "Explore game apps", "games"),
            ("wrench.and.screwdriver.fill", "Utilities", "Useful tools and services", "tools"),
            ("square.grid.2x2.fill", "More Apps", "Apps from other categories", "other")
        ]
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                hero
                HStack {
                    sectionHeading(isArabic ? "استكشف المتجر" : "EXPLORE STORE")
                    Spacer()
                    Button(action: { openStore("all") }) {
                        HStack(spacing: 5) {
                            Text(isArabic ? "عرض الكل" : "VIEW ALL")
                            Image(systemName: isArabic ? "arrow.left" : "arrow.right")
                        }
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(gold)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("home_view_all")
                }
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 11) {
                    ForEach(0..<categories.count, id: \.self) { index in
                        let item = categories[index]
                        Button(action: { openStore(item.3) }) {
                            HStack(spacing: 11) {
                                Image(systemName: item.0)
                                    .font(.system(size: 19, weight: .semibold))
                                    .foregroundStyle(gold)
                                    .frame(width: 42, height: 42)
                                    .background(gold.opacity(0.12))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.1)
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                    Text(item.2)
                                        .font(.system(size: 9))
                                        .foregroundStyle(.gray)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(11)
                            .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
                            .background(panel)
                            .overlay(RoundedRectangle(cornerRadius: 15).stroke(gold.opacity(0.16), lineWidth: 1))
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("home_category_\(item.3)")
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    sectionHeading(isArabic ? "متجر ALMASIH" : "ALMASIH STORE")
                    HStack(spacing: 13) {
                        Image(systemName: "square.stack.3d.up.fill")
                            .font(.system(size: 27))
                            .foregroundStyle(gold)
                            .frame(width: 54, height: 54)
                            .background(gold.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                        VStack(alignment: .leading, spacing: 5) {
                            Text(isArabic ? "تطبيقاتك في مكان واحد" : "Your apps in one place")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                            Text(isArabic ? "تصفح التطبيقات المنشورة وابحث حسب التصنيف." : "Browse published apps and search by category.")
                                .font(.system(size: 10))
                                .foregroundStyle(.gray)
                        }
                        Spacer(minLength: 0)
                    }
                    Button(action: { openStore("all") }) {
                        HStack {
                            Text(isArabic ? "الدخول إلى المتجر" : "OPEN STORE")
                            Spacer()
                            Image(systemName: isArabic ? "arrow.left" : "arrow.right")
                        }
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(.black)
                        .padding(14)
                        .background(gold)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
                .padding(15)
                .background(panel)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(gold.opacity(0.2), lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 18))
                Text(isArabic ? "ALMASIH • منصة التطبيقات" : "ALMASIH • APPLICATION PLATFORM")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.4)
                    .foregroundStyle(.gray)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 3)
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 8)
        }
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text(isArabic ? "مرحباً بك في" : "WELCOME TO")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(gold)
                    Text("ALMASIH")
                        .font(.system(size: 27, weight: .black))
                        .tracking(2)
                        .foregroundStyle(.white)
                    Text(isArabic ? "اكتشف عالم التطبيقات" : "DISCOVER YOUR APP WORLD")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.78))
                }
                Spacer()
                Text("☦︎")
                    .font(.system(size: 48, weight: .regular))
                    .foregroundStyle(gold)
            }
            Rectangle()
                .fill(gold.opacity(0.35))
                .frame(height: 1)
            Text(isArabic ? "وجهتك للتطبيقات والألعاب والأدوات، بتجربة داكنة أنيقة." : "Your destination for apps, games and utilities in an elegant dark experience.")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)
            Button(action: { openStore("all") }) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkle.magnifyingglass")
                    Text(isArabic ? "ابدأ الاستكشاف" : "START EXPLORING")
                }
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(.black)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(gold)
                .clipShape(RoundedRectangle(cornerRadius: 11))
            }
            .buttonStyle(.plain)
                .accessibilityIdentifier("home_start_exploring")
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [Color(red: 0.19, green: 0.14, blue: 0.065), Color(red: 0.055, green: 0.05, blue: 0.04)], startPoint: .topLeading, endPoint: .bottomTrailing))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(gold.opacity(0.3), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func sectionHeading(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .heavy))
            .tracking(1)
            .foregroundStyle(.white)
    }
}
