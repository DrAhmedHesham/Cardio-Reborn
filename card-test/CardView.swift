import SwiftUI
import PDFKit

// MARK: - PDF bridge (used by CardStore)

enum PDFKitBridge {
    static func document(from image: UIImage) -> Data? {
        let doc = PDFDocument()
        guard let page = PDFPage(image: image) else { return nil }
        doc.insert(page, at: 0)
        return doc.dataRepresentation()
    }
}

// MARK: - Card detail (Hero + Rail)

struct CardDetailView: View {
    @EnvironmentObject var store: CardStore

    let card: WalletCard
    let others: [WalletCard]
    let autoRespring: Bool
    let onPick: (WalletCard) -> Void
    let onClose: () -> Void

    @State private var showPicker = false
    @State private var pickedImage = UIImage()
    @State private var appeared = false
    @State private var glow: Color = Color(red: 0.49, green: 0.42, blue: 1)

    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
                .onTapGesture { onClose() }

            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 8)
                hero
                Text(card.name)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.primary)
                    .padding(.top, 22)
                actions
                Spacer(minLength: 8)
                if !others.isEmpty { rail }
            }
            .padding(.bottom, 24)
        }
        .onAppear {
            refreshGlow()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { appeared = true }
        }
        .onChange(of: card) { _ in refreshGlow() }
        .sheet(isPresented: $showPicker) {
            ImagePicker(sourceType: .photoLibrary, selectedImage: $pickedImage)
        }
        .onChange(of: pickedImage) { img in
            guard img.size != .zero else { return }
            store.apply(img, to: card, respring: autoRespring)
            if !autoRespring { onClose() }
        }
    }

    private func refreshGlow() {
        if let c = UIImage(contentsOfFile: card.imagePath)?.averageColor {
            glow = Color(c)
        }
    }

    private var topBar: some View {
        HStack {
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.primary)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.primary.opacity(0.1)))
            }
            .accessibilityLabel("Close")
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
    }

    private var hero: some View {
        ZStack {
            Circle()
                .fill(glow)
                .frame(width: 320, height: 320)
                .blur(radius: 70)
                .opacity(appeared ? 0.5 : 0)

            Group {
                if let ui = UIImage(contentsOfFile: card.imagePath) {
                    Image(uiImage: ui).resizable()
                } else {
                    RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemBackground))
                }
            }
            .aspectRatio(1.586, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.primary.opacity(0.12), lineWidth: 1))
            .shadow(color: .black.opacity(0.4), radius: 26, x: 0, y: 18)
            .padding(.horizontal, 36)
            .scaleEffect(appeared ? 1 : 0.92)
        }
    }

    private var actions: some View {
        HStack(spacing: 12) {
            Button { showPicker = true } label: {
                Label("Customize", systemImage: "photo.on.rectangle.angled")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(LinearGradient(colors: [Color(red: 0.49, green: 0.42, blue: 1),
                                                          Color(red: 0.29, green: 0.25, blue: 0.69)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                    )
            }

            if card.hasBackup {
                Button { store.restore(card, respring: autoRespring); if !autoRespring { onClose() } } label: {
                    Label("Restore", systemImage: "arrow.counterclockwise")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.primary.opacity(0.1)))
                }
            }
        }
        .padding(.horizontal, 36)
        .padding(.top, 20)
    }

    private var rail: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("More cards")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 24)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(others) { c in
                        CardFace(card: c)
                            .frame(width: 118)
                            .onTapGesture { onPick(c) }
                    }
                }
                .padding(.horizontal, 24)
            }
        }
    }
}

// MARK: - Average color (Core Graphics, no CoreImage/GL context)

extension UIImage {
    var averageColor: UIColor? {
        guard let cg = cgImage else { return nil }
        var pixel = [UInt8](repeating: 0, count: 4)
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(data: &pixel, width: 1, height: 1,
                                  bitsPerComponent: 8, bytesPerRow: 4, space: cs,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.interpolationQuality = .medium
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        let a = CGFloat(pixel[3]) / 255
        guard a > 0 else { return UIColor(white: 0.5, alpha: 1) }
        return UIColor(red: CGFloat(pixel[0]) / 255 / a,
                       green: CGFloat(pixel[1]) / 255 / a,
                       blue: CGFloat(pixel[2]) / 255 / a, alpha: 1)
    }
}
