import SwiftUI

// MARK: - Model

struct WalletCard: Identifiable, Hashable {
    let id: String          // folder name, e.g. "<uuid>.pkpass"
    let dir: String         // full path to the pass folder
    let imagePath: String   // full path to cardBackgroundCombined + format
    let format: String      // "@2x.png" or ".pdf"
    var name: String
    var hasBackup: Bool
}

enum HomeLayout: String, CaseIterable, Identifiable {
    case stack, grid
    var id: String { rawValue }
    var label: String { self == .stack ? "Stack" : "Grid" }
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - Store

let cardHelper = ObjcHelper()

final class CardStore: ObservableObject {
    @Published var cards: [WalletCard] = []
    @Published var log: [String] = []

    static let root = "/var/mobile/Library/Passes/Cards/"
    private let fm = FileManager.default

    func reload() {
        cards = scan()
    }

    private func note(_ s: String) {
        let stamp = ISO8601DateFormatter().string(from: Date())
        log.append("[\(stamp)] \(s)")
        if log.count > 40 { log.removeFirst(log.count - 40) }
    }

    private func scan() -> [WalletCard] {
        var out: [WalletCard] = []
        guard let passes = try? fm.contentsOfDirectory(atPath: Self.root) else {
            note("scan: cannot read \(Self.root)")
            return []
        }
        for pass in passes.sorted() where pass.hasSuffix("pkpass") {
            let dir = Self.root + pass
            let base = dir + "/cardBackgroundCombined"
            let format: String
            if fm.fileExists(atPath: base + "@2x.png") { format = "@2x.png" }
            else if fm.fileExists(atPath: base + ".pdf") { format = ".pdf" }
            else { continue }
            let card = WalletCard(
                id: pass,
                dir: dir,
                imagePath: base + format,
                format: format,
                name: readName(dir: dir),
                hasBackup: fm.fileExists(atPath: base + format + ".backup")
            )
            out.append(card)
        }
        note("scan: found \(out.count) card(s)")
        return out
    }

    private func readName(dir: String) -> String {
        let p = dir + "/pass.json"
        guard let data = fm.contents(atPath: p),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return "Wallet card" }
        if let s = obj["organizationName"] as? String, !s.isEmpty { return s }
        if let s = obj["description"] as? String, !s.isEmpty { return s }
        return "Wallet card"
    }

    private func clearCache(for card: WalletCard) {
        let cachePath = Self.root + card.id.replacingOccurrences(of: "pkpass", with: "cache")
        try? fm.removeItem(atPath: cachePath)
    }

    // MARK: Apply / restore

    func apply(_ image: UIImage, to card: WalletCard, respring: Bool) {
        let base = card.dir + "/cardBackgroundCombined"
        do {
            switch card.format {
            case "@2x.png":
                guard let data = image.pngData() else { throw CardError.encode }
                if !fm.fileExists(atPath: base + "@2x.png.backup") {
                    try? fm.moveItem(atPath: base + "@2x.png", toPath: base + "@2x.png.backup")
                } else {
                    try? fm.removeItem(atPath: base + "@2x.png")
                }
                try data.write(to: URL(fileURLWithPath: base + "@2x.png"))
            case ".pdf":
                guard let data = PDFKitBridge.document(from: image) else { throw CardError.encode }
                if !fm.fileExists(atPath: base + ".pdf.backup") {
                    try? fm.moveItem(atPath: base + ".pdf", toPath: base + ".pdf.backup")
                } else {
                    try? fm.removeItem(atPath: base + ".pdf")
                }
                try data.write(to: URL(fileURLWithPath: base + ".pdf"))
            default:
                throw CardError.format
            }
            clearCache(for: card)
            note("apply: \(card.name) ok")
            finish(respring: respring)
        } catch {
            note("apply: \(card.name) failed — \(error.localizedDescription)")
        }
    }

    func restore(_ card: WalletCard, respring: Bool) {
        let base = card.dir + "/cardBackgroundCombined" + card.format
        do {
            try? fm.removeItem(atPath: base)
            try fm.moveItem(atPath: base + ".backup", toPath: base)
            clearCache(for: card)
            note("restore: \(card.name) ok")
            finish(respring: respring)
        } catch {
            note("restore: \(card.name) failed — \(error.localizedDescription)")
        }
    }

    private func finish(respring: Bool) {
        if respring {
            cardHelper.respring()
        } else {
            reload()
        }
    }

    enum CardError: LocalizedError {
        case encode, format
        var errorDescription: String? {
            switch self {
            case .encode: return "Could not encode the selected image."
            case .format: return "Unknown card format."
            }
        }
    }
}

// MARK: - Root

struct ContentView: View {
    @StateObject private var store = CardStore()
    @AppStorage("homeLayout") private var layoutRaw = HomeLayout.stack.rawValue
    @AppStorage("autoRespring") private var autoRespring = true
    @AppStorage("appearance") private var appearanceRaw = AppearanceMode.system.rawValue

    @State private var selected: WalletCard?
    @State private var showSettings = false
    @State private var reloadSpin = 0.0

    private var layout: HomeLayout { HomeLayout(rawValue: layoutRaw) ?? .stack }
    private var appearance: AppearanceMode { AppearanceMode(rawValue: appearanceRaw) ?? .system }
    private var appVersion: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0" }

    var body: some View {
        ZStack {
            AppBackground()

            VStack(spacing: 0) {
                header
                if store.cards.isEmpty {
                    emptyState
                } else {
                    ScrollView(showsIndicators: false) {
                        Group {
                            if layout == .stack {
                                WalletStack(cards: store.cards) { tap(on: $0) }
                            } else {
                                CardGrid(cards: store.cards) { tap(on: $0) }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 24)
                    }
                }
                Text("Cardio Reborn · v\(appVersion)")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .padding(.bottom, 8)
            }

            if let card = selected {
                CardDetailView(
                    card: card,
                    others: store.cards.filter { $0.id != card.id },
                    autoRespring: autoRespring,
                    onPick: { switchTo($0) },
                    onClose: { close() }
                )
                .environmentObject(store)
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .preferredColorScheme(appearance.scheme)
        .sheet(isPresented: $showSettings) {
            SettingsView().environmentObject(store)
                .preferredColorScheme(appearance.scheme)
        }
        .onAppear { store.reload() }
    }

    private var header: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.52, green: 0.45, blue: 1),
                                    Color(red: 0.11, green: 0.72, blue: 0.55)],
                           startPoint: .leading, endPoint: .trailing)
                .mask(Text("Cardio Reborn").font(.system(size: 26, weight: .bold, design: .rounded)))
                .frame(height: 34)

            HStack(spacing: 10) {
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { reloadSpin += 360 }
                    store.reload()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                        .rotationEffect(.degrees(reloadSpin))
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(Color.primary.opacity(0.1)))
                }
                .accessibilityLabel("Reload cards")

                Button { showSettings = true } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(Color.primary.opacity(0.1)))
                }
                .accessibilityLabel("Settings")
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 16)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "creditcard")
                .font(.system(size: 44, weight: .light))
                .foregroundColor(.secondary)
            Text("No cards found")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
            Text("Add a card to Apple Wallet, then reopen Cardio Reborn.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 48)
            Spacer()
        }
    }

    private func tap(on card: WalletCard) {
        withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) { selected = card }
    }
    private func switchTo(_ card: WalletCard) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { selected = card }
    }
    private func close() {
        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) { selected = nil }
    }
}

// MARK: - Layouts

struct WalletStack: View {
    let cards: [WalletCard]
    let onTap: (WalletCard) -> Void

    var body: some View {
        VStack(spacing: -118) {
            ForEach(cards) { card in
                CardFace(card: card)
                    .onTapGesture { onTap(card) }
            }
        }
        .padding(.bottom, 118)
    }
}

struct CardGrid: View {
    let cards: [WalletCard]
    let onTap: (WalletCard) -> Void

    private let cols = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        LazyVGrid(columns: cols, spacing: 14) {
            ForEach(cards) { card in
                VStack(spacing: 8) {
                    CardFace(card: card)
                    Text(card.name)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                .onTapGesture { onTap(card) }
            }
        }
    }
}

// MARK: - Card face

struct CardFace: View {
    let card: WalletCard

    var body: some View {
        Group {
            if let ui = UIImage(contentsOfFile: card.imagePath) {
                Image(uiImage: ui).resizable()
            } else {
                RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemBackground))
                    .overlay(Image(systemName: "creditcard").foregroundColor(.secondary))
            }
        }
        .aspectRatio(1.586, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.primary.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.35), radius: 16, x: 0, y: 10)
    }
}

// MARK: - Shared background

struct AppBackground: View {
    var body: some View {
        ZStack {
            Color(.systemBackground)
            RadialGradient(colors: [Color(red: 0.49, green: 0.42, blue: 1).opacity(0.16), .clear],
                           center: .topTrailing, startRadius: 10, endRadius: 520)
            RadialGradient(colors: [Color(red: 0.11, green: 0.62, blue: 0.47).opacity(0.12), .clear],
                           center: .bottomLeading, startRadius: 10, endRadius: 480)
        }
        .ignoresSafeArea()
    }
}
