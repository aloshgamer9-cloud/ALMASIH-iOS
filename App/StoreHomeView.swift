import SwiftUI

private struct ALMASIHStoreItem: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let category: String
    let icon: String
    let description: String
    let isFeatured: Bool
}

struct StoreHomeView: View {
    @AppStorage("appLanguage") private var appLanguage = "ar"

    @State private var searchText = ""
    @State private var selectedCategory: String

    init(initialCategory: String = "all") {
        _selectedCategory = State(initialValue: initialCategory)
    }
    @State private var favorites: Set<String> = []
    @State private var selectedItem: ALMASIHStoreItem?
    @State private var selectedStoreSection = "store"

    private let accent = Color(red: 0.78, green: 0.62, blue: 0.34)
    private let background = Color(red: 0.025, green: 0.023, blue: 0.018)

    private var isArabic: Bool { appLanguage == "ar" }

    private var categories: [(id: String, title: String, icon: String)] {
        isArabic ? [
            ("all", "الكل", "square.grid.2x2"),
            ("apps", "تطبيقات", "app"),
            ("games", "ألعاب", "gamecontroller"),
            ("tools", "أدوات", "wrench.and.screwdriver"),
            ("social", "تواصل", "bubble.left.and.bubble.right"),
            ("entertainment", "ترفيه", "play.rectangle"),
            ("education", "تعليم", "graduationcap"),
            ("productivity", "إنتاجية", "checkmark.seal"),
            ("books", "كتب", "books.vertical"),
            ("favorites", "المفضلة", "heart")
        ] : [
            ("all", "All", "square.grid.2x2"),
            ("apps", "Apps", "app"),
            ("games", "Games", "gamecontroller"),
            ("tools", "Tools", "wrench.and.screwdriver"),
            ("social", "Social", "bubble.left.and.bubble.right"),
            ("entertainment", "Entertainment", "play.rectangle"),
            ("education", "Education", "graduationcap"),
            ("productivity", "Productivity", "checkmark.seal"),
            ("books", "Books", "books.vertical"),
            ("favorites", "Favorites", "heart")
        ]
    }

    private var catalog: [ALMASIHStoreItem] {
        [
            ALMASIHStoreItem(
                id: "monitor",
                name: "ALMASIH Monitor",
                subtitle: isArabic ? "مراقبة معلومات الجهاز" : "Device information monitor",
                category: "tools",
                icon: "waveform.path",
                description: isArabic
                    ? "معاينة لقسم مراقبة الجهاز والشبكة ضمن منصة ALMASIH."
                    : "A preview of the device and network monitoring section in ALMASIH.",
                isFeatured: true
            ),
            ALMASIHStoreItem(
                id: "network",
                name: "ALMASIH Network",
                subtitle: isArabic ? "أدوات الاتصال والشبكة" : "Connection and network tools",
                category: "tools",
                icon: "wifi",
                description: isArabic
                    ? "معاينة لأدوات فحص حالة الاتصال وبيانات الشبكة."
                    : "A preview of connection status and network utilities.",
                isFeatured: true
            ),
            ALMASIHStoreItem(
                id: "games",
                name: isArabic ? "منطقة الألعاب" : "Game Zone",
                subtitle: isArabic ? "قسم الألعاب - قريباً" : "Games category - coming soon",
                category: "games",
                icon: "gamecontroller.fill",
                description: isArabic
                    ? "سيُضاف هذا القسم عند تجهيز كتالوج الألعاب ومراجعة محتواه."
                    : "This section will be populated when the game catalog is ready and reviewed.",
                isFeatured: false
            ),
            ALMASIHStoreItem(
                id: "apps",
                name: isArabic ? "تطبيقات المجتمع" : "Community Apps",
                subtitle: isArabic ? "تطبيقات المطورين - قريباً" : "Developer apps - coming soon",
                category: "apps",
                icon: "square.stack.3d.up.fill",
                description: isArabic
                    ? "مساحة مخصصة للتطبيقات التي تُنشر بعد مراجعتها."
                    : "A space for applications after they have been submitted and reviewed.",
                isFeatured: false
            )
        ]
    }

    private var filteredItems: [ALMASIHStoreItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        return catalog.filter { item in
            let matchesCategory: Bool
            switch selectedCategory {
            case "apps":
                matchesCategory = item.category == "apps"
            case "games":
                matchesCategory = item.category == "games"
            case "tools", "social", "entertainment", "education", "productivity", "books":
                matchesCategory = item.category == selectedCategory
            case "favorites":
                matchesCategory = favorites.contains(item.id)
            default:
                matchesCategory = true
            }

            let matchesSearch = query.isEmpty ||
                item.name.localizedCaseInsensitiveContains(query) ||
                item.subtitle.localizedCaseInsensitiveContains(query)

            return matchesCategory && matchesSearch
        }
    }

    private var featuredItems: [ALMASIHStoreItem] {
        filteredItems.filter(\.isFeatured)
    }

    var body: some View {
        ZStack {
            background.ignoresSafeArea()

            VStack(spacing: 0) {
                storeSectionSwitcher
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 12)

                if selectedStoreSection == "apps" {
                    AppCenterView(isArabic: isArabic)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 20) {
                            storeHeader
                            searchBar
                            heroCard
                            categorySection

                            if selectedCategory == "all" && searchText.isEmpty {
                                featuredSection
                            }

                            catalogSection
                            developerNotice
                            footer
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .padding(.bottom, 24)
                    }
                }
            }
        }
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
        .sheet(item: $selectedItem) { item in
            StoreItemDetailView(
                item: item,
                isArabic: isArabic,
                isFavorite: favorites.contains(item.id),
                accent: accent,
                onToggleFavorite: { toggleFavorite(item) }
            )
        }
    }

    private var storeSectionSwitcher: some View {
        HStack(spacing: 8) {
            storeSectionButton(
                title: isArabic ? "المتجر" : "STORE",
                icon: "bag",
                section: "store"
            )
            storeSectionButton(
                title: isArabic ? "تطبيقاتي" : "MY APPS",
                icon: "square.grid.2x2",
                section: "apps"
            )
        }
        .padding(5)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func storeSectionButton(title: String, icon: String, section: String) -> some View {
        let isSelected = selectedStoreSection == section

        return Button {
            selectedStoreSection = section
        } label: {
            Label(title, systemImage: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(isSelected ? .black : .white.opacity(0.8))
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(isSelected ? accent : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("store_section_\\(section)")
    }

    private var storeHeader: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 15)
                    .fill(accent.opacity(0.14))
                    .frame(width: 50, height: 50)

                Text("☦︎")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(accent)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("ALMASIH STORE")
                    .font(.system(size: 15, weight: .heavy))
                    .tracking(1.5)
                    .foregroundStyle(accent)

                Text(isArabic ? "متجر التطبيقات والألعاب" : "Apps & Games Marketplace")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .accessibilityIdentifier("store_home_title")
            }

            Spacer()

            Image(systemName: "bell")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
                .frame(width: 42, height: 42)
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 13))
                .accessibilityHidden(true)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(accent)

            TextField(
                isArabic ? "ابحث عن تطبيق أو لعبة..." : "Search apps or games...",
                text: $searchText
            )
            .font(.system(size: 13))
            .foregroundStyle(.white)
            .tint(accent)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .accessibilityIdentifier("store_search_field")

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.gray)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isArabic ? "مسح البحث" : "Clear search")
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .background(Color(red: 0.12, green: 0.105, blue: 0.075))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var heroCard: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 22)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.04, green: 0.25, blue: 0.12),
                            Color(red: 0.025, green: 0.11, blue: 0.06),
                            Color(red: 0.055, green: 0.07, blue: 0.06)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .fill(accent.opacity(0.16))
                .frame(width: 150, height: 150)
                .blur(radius: 34)
                .offset(x: 210, y: -45)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(isArabic ? "اكتشف عالمك الرقمي" : "EXPLORE YOUR DIGITAL WORLD")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1)
                        .foregroundStyle(accent)

                    Text(isArabic ? "تطبيقاتك وألعابك\nفي مكان واحد" : "Apps and games.\nAll in one place.")
                        .font(.system(size: 23, weight: .heavy))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(isArabic ? "تجربة متجر ALMASIH" : "The ALMASIH Store experience")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.7))
                }

                Spacer(minLength: 0)

                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(accent.opacity(0.85))
                    .accessibilityHidden(true)
            }
            .padding(18)
        }
        .frame(minHeight: 158)
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(accent.opacity(0.24), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 11) {
            sectionTitle(isArabic ? "التصنيفات" : "CATEGORIES")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 9) {
                    ForEach(categories, id: \.id) { category in
                        let isSelected = selectedCategory == category.id

                        Button {
                            selectedCategory = category.id
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: category.icon)
                                    .font(.system(size: 12, weight: .semibold))
                                Text(category.title)
                                    .font(.system(size: 11, weight: .bold))
                            }
                            .foregroundStyle(isSelected ? .black : .white)
                            .padding(.horizontal, 14)
                            .frame(height: 38)
                            .background(isSelected ? accent : accent.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("store_category_\(category.id)")
                    }
                }
            }
        }
    }

    private var featuredSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionTitle(isArabic ? "المميز" : "FEATURED")
                Spacer()
                Text(isArabic ? "معاينة" : "PREVIEW")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(accent)
            }

            ForEach(featuredItems) { item in
                storeRow(item)
            }
        }
    }

    private var catalogSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionTitle(isArabic ? "استكشف المتجر" : "EXPLORE STORE")
                Spacer()
                Text("\(filteredItems.count)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(accent)
            }

            if filteredItems.isEmpty {
                VStack(spacing: 9) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 28))
                        .foregroundStyle(.gray)
                    Text(isArabic ? "ماكو نتائج مطابقة" : "No matching items")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(isArabic ? "جرّب كلمة بحث أو تصنيف ثاني." : "Try another search or category.")
                        .font(.system(size: 11))
                        .foregroundStyle(.gray)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .background(Color.white.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible())],
                    spacing: 11
                ) {
                    ForEach(filteredItems) { item in
                        storeGridCard(item)
                    }
                }
            }
        }
    }

    private var developerNotice: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "hammer.fill")
                .font(.system(size: 20))
                .foregroundStyle(accent)
                .frame(width: 42, height: 42)
                .background(accent.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 5) {
                Text(isArabic ? "منصة المطورين" : "DEVELOPER PLATFORM")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(.white)

                Text(
                    isArabic
                    ? "نشر التطبيقات وحسابات المطورين ستُضاف بعد تجهيز الخادم ونظام المراجعة."
                    : "Developer accounts and app publishing will be added after the backend and review system are ready."
                )
                .font(.system(size: 10))
                .foregroundStyle(.gray)
                .fixedSize(horizontal: false, vertical: true)

                Text(isArabic ? "قريباً" : "COMING SOON")
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundStyle(accent)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color(red: 0.11, green: 0.095, blue: 0.07))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var footer: some View {
        VStack(spacing: 5) {
            Text("☦︎  ALMASIH STORE")
                .font(.system(size: 10, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(accent.opacity(0.8))

            Text(
                isArabic
                ? "المحتوى الظاهر حالياً معاينة أولية للواجهة."
                : "The current catalog is a preview of the interface."
            )
            .font(.system(size: 9))
            .foregroundStyle(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private func storeRow(_ item: ALMASIHStoreItem) -> some View {
        Button {
            selectedItem = item
        } label: {
            HStack(spacing: 12) {
                itemIcon(item, size: 48)

                VStack(alignment: .leading, spacing: 5) {
                    Text(item.name)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(item.subtitle)
                        .font(.system(size: 10))
                        .foregroundStyle(.gray)
                        .lineLimit(2)
                    Text(isArabic ? "معاينة" : "PREVIEW")
                        .font(.system(size: 8, weight: .heavy))
                        .foregroundStyle(accent)
                }

                Spacer(minLength: 4)

                Image(systemName: "chevron.left")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.gray)
            }
            .padding(12)
            .background(Color(red: 0.105, green: 0.09, blue: 0.065))
            .overlay(
                RoundedRectangle(cornerRadius: 15)
                    .stroke(Color.white.opacity(0.07), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 15))
        }
        .buttonStyle(.plain)
    }

    private func storeGridCard(_ item: ALMASIHStoreItem) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                itemIcon(item, size: 45)
                Spacer()
                Button {
                    toggleFavorite(item)
                } label: {
                    Image(systemName: favorites.contains(item.id) ? "heart.fill" : "heart")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(favorites.contains(item.id) ? .red : .gray)
                        .frame(width: 30, height: 30)
                        .background(Color.white.opacity(0.05))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isArabic ? "تبديل المفضلة" : "Toggle favorite")
                .accessibilityIdentifier("store_favorite_\\(item.id)")
            }

            Button {
                selectedItem = item
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Text(item.name)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(item.subtitle)
                        .font(.system(size: 9))
                        .foregroundStyle(.gray)
                        .lineLimit(2)
                        .frame(minHeight: 26, alignment: .topLeading)

                    Text(isArabic ? "معاينة" : "PREVIEW")
                        .font(.system(size: 8, weight: .heavy))
                        .foregroundStyle(accent)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("store_item_\\(item.id)")
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05))
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }

    private func itemIcon(_ item: ALMASIHStoreItem, size: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 13)
            .fill(accent.opacity(0.13))
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: item.icon)
                    .font(.system(size: size * 0.43, weight: .semibold))
                    .foregroundStyle(accent)
            }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .heavy, design: .rounded))
            .tracking(1)
            .foregroundStyle(.white)
    }

    private func toggleFavorite(_ item: ALMASIHStoreItem) {
        if favorites.contains(item.id) {
            favorites.remove(item.id)
        } else {
            favorites.insert(item.id)
        }
    }
}

private struct StoreItemDetailView: View {
    let item: ALMASIHStoreItem
    let isArabic: Bool
    let isFavorite: Bool
    let accent: Color
    let onToggleFavorite: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 17) {
                Capsule()
                    .fill(Color.white.opacity(0.22))
                    .frame(width: 38, height: 5)
                    .padding(.top, 10)

                RoundedRectangle(cornerRadius: 22)
                    .fill(accent.opacity(0.13))
                    .frame(width: 82, height: 82)
                    .overlay {
                        Image(systemName: item.icon)
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(accent)
                    }

                Text(item.name)
                    .font(.title2.bold())
                    .foregroundStyle(.white)

                Text(item.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.gray)

                Text(item.description)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 10)

                Text(
                    isArabic
                    ? "هذا عنصر تجريبي للعرض فقط، ولا يتوفر تنزيل حالياً."
                    : "This is a preview item. Downloads are not available yet."
                )
                .font(.caption)
                .foregroundStyle(.orange)
                .multilineTextAlignment(.center)

                Button(action: onToggleFavorite) {
                    Label(
                        isFavorite
                            ? (isArabic ? "إزالة من المفضلة" : "Remove from Favorites")
                            : (isArabic ? "إضافة إلى المفضلة" : "Add to Favorites"),
                        systemImage: isFavorite ? "heart.slash" : "heart"
                    )
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(accent)
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                }
                .buttonStyle(.plain)

                Button(isArabic ? "إغلاق" : "Close") {
                    dismiss()
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.gray)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 22)
        }
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
    }
}
