import SwiftUI
import MessageUI

// MARK: - Photo picker

struct ImagePicker: UIViewControllerRepresentable {
    @Environment(\.presentationMode) private var presentationMode
    var sourceType: UIImagePickerController.SourceType = .photoLibrary
    @Binding var selectedImage: UIImage

    func makeUIViewController(context: UIViewControllerRepresentableContext<ImagePicker>) -> UIImagePickerController {
        let imagePicker = UIImagePickerController()
        imagePicker.allowsEditing = false
        imagePicker.sourceType = sourceType
        imagePicker.delegate = context.coordinator
        return imagePicker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: UIViewControllerRepresentableContext<ImagePicker>) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        var parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[UIImagePickerController.InfoKey.originalImage] as? UIImage {
                parent.selectedImage = image
            }
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - App mark (F2 icon, drawn in SwiftUI)

struct AppMark: View {
    var size: CGFloat = 92
    private var cardW: CGFloat { size * 0.60 }
    private var cardH: CGFloat { size * 0.36 }

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
            .fill(LinearGradient(colors: [Color(red: 0.09, green: 0.153, blue: 0.122),
                                          Color(red: 0.039, green: 0.071, blue: 0.059)],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
            .overlay(
                ZStack {
                    fanCard(Color(red: 0.098, green: 0.71, blue: 0.545)).rotationEffect(.degrees(-25), anchor: .bottom)
                    fanCard(Color(red: 0.902, green: 0.698, blue: 0.302)).rotationEffect(.degrees(0), anchor: .bottom)
                    fanCard(Color(red: 1.0, green: 0.353, blue: 0.302), chip: true).rotationEffect(.degrees(25), anchor: .bottom)
                }
                .offset(y: -size * 0.05)
            )
            .overlay(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1))
    }

    private func fanCard(_ c: Color, chip: Bool = false) -> some View {
        RoundedRectangle(cornerRadius: size * 0.075, style: .continuous)
            .fill(c)
            .frame(width: cardW, height: cardH)
            .overlay(alignment: .topLeading) {
                if chip {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Color.black.opacity(0.16))
                        .frame(width: cardW * 0.22, height: cardH * 0.3)
                        .padding(.leading, cardW * 0.12)
                        .padding(.top, cardH * 0.28)
                }
            }
            .shadow(color: .black.opacity(0.28), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject var store: CardStore
    @Environment(\.presentationMode) private var presentationMode
    @AppStorage("homeLayout") private var layoutRaw = HomeLayout.stack.rawValue
    @AppStorage("autoRespring") private var autoRespring = true
    @AppStorage("appearance") private var appearanceRaw = AppearanceMode.system.rawValue

    @State private var showMail = false

    private let githubURL = URL(string: "https://github.com/DrAhmedHesham/Cardio-Reborn")!
    private let devEmail = "mail@drahmed.me"

    var body: some View {
        ZStack(alignment: .top) {
            AppBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    identity
                    group("Appearance") {
                        settingRow("paintbrush.fill", Color(red: 0.49, green: 0.42, blue: 1),
                                   "Theme", "Follow system, or force light or dark") {
                            Picker("", selection: $appearanceRaw) {
                                ForEach(AppearanceMode.allCases) { Text($0.label).tag($0.rawValue) }
                            }
                            .pickerStyle(.menu)
                            .tint(.secondary)
                        }
                        rowDivider
                        settingRow("rectangle.stack.fill", Color(red: 0.0, green: 0.62, blue: 0.9),
                                   "Home layout", "Stack or grid") {
                            Picker("", selection: $layoutRaw) {
                                ForEach(HomeLayout.allCases) { Text($0.label).tag($0.rawValue) }
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 130)
                        }
                        rowDivider
                        settingRow("bolt.fill", Color(red: 0.11, green: 0.62, blue: 0.47),
                                   "Auto-respring", "Respring after applying artwork") {
                            Toggle("", isOn: $autoRespring).labelsHidden()
                        }
                    }

                    group("Support") {
                        tapRow("chevron.left.forwardslash.chevron.right", Color(white: 0.3),
                               "GitHub", "Source code and updates", "arrow.up.right") {
                            UIApplication.shared.open(githubURL)
                        }
                        rowDivider
                        tapRow("envelope.fill", Color(red: 1.0, green: 0.45, blue: 0.3),
                               "Email the developer", "Send a debug report", "chevron.right") {
                            emailDeveloper()
                        }
                    }

                    Text("Customize Apple Wallet card artwork on-device. Made for TrollStore.")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                        .padding(.top, 22)
                        .padding(.bottom, 40)
                }
                .padding(.top, 54)
            }

            closeButton
        }
        .preferredColorScheme(AppearanceMode(rawValue: appearanceRaw)?.scheme)
        .sheet(isPresented: $showMail) {
            MailComposer(recipient: devEmail,
                         subject: "Cardio Reborn debug report",
                         body: "Describe the issue here:\n\n\n—\n" + DebugReport.build(store: store),
                         attachment: DebugReport.build(store: store))
        }
    }

    // MARK: identity header

    private var identity: some View {
        VStack(spacing: 12) {
            AppMark(size: 92)
                .shadow(color: .black.opacity(0.35), radius: 16, x: 0, y: 10)
            VStack(spacing: 3) {
                Text("Cardio Reborn")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Text("Version \(appVersion)")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 26)
    }

    private var closeButton: some View {
        HStack {
            Spacer()
            Button { presentationMode.wrappedValue.dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.primary)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Color.primary.opacity(0.1)))
            }
            .accessibilityLabel("Close")
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
    }

    // MARK: building blocks

    private func group<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.secondary)
                .padding(.leading, 6)
            VStack(spacing: 0) { content() }
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(.secondarySystemBackground)))
        }
        .padding(.horizontal, 20)
        .padding(.top, 22)
    }

    private var rowDivider: some View {
        Rectangle().fill(Color.primary.opacity(0.07)).frame(height: 1).padding(.leading, 62)
    }

    private func settingRow<Trailing: View>(_ icon: String, _ tint: Color, _ title: String, _ subtitle: String,
                                            @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack(spacing: 12) {
            badge(icon, tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15, weight: .medium)).foregroundColor(.primary)
                Text(subtitle).font(.system(size: 11.5)).foregroundColor(.secondary).lineLimit(1)
            }
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.horizontal, 14).padding(.vertical, 13)
    }

    private func tapRow(_ icon: String, _ tint: Color, _ title: String, _ subtitle: String,
                        _ trailing: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            settingRow(icon, tint, title, subtitle) {
                Image(systemName: trailing).font(.system(size: 13, weight: .semibold)).foregroundColor(.secondary)
            }
        }
        .buttonStyle(.plain)
    }

    private func badge(_ icon: String, _ tint: Color) -> some View {
        Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundColor(.white)
            .frame(width: 34, height: 34)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(tint))
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0"
    }

    private func emailDeveloper() {
        if MFMailComposeViewController.canSendMail() {
            showMail = true
        } else {
            let report = DebugReport.build(store: store)
            let body = "Describe the issue here:\n\n\n—\n" + report
            var comps = URLComponents()
            comps.scheme = "mailto"
            comps.path = devEmail
            comps.queryItems = [URLQueryItem(name: "subject", value: "Cardio Reborn debug report"),
                                URLQueryItem(name: "body", value: body)]
            if let url = comps.url { UIApplication.shared.open(url) }
        }
    }
}

// MARK: - Mail composer

struct MailComposer: UIViewControllerRepresentable {
    @Environment(\.presentationMode) private var presentationMode
    let recipient: String
    let subject: String
    let body: String
    var attachment: String?

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let vc = MFMailComposeViewController()
        vc.mailComposeDelegate = context.coordinator
        vc.setToRecipients([recipient])
        vc.setSubject(subject)
        vc.setMessageBody(body, isHTML: false)
        if let a = attachment, let data = a.data(using: .utf8) {
            vc.addAttachmentData(data, mimeType: "text/plain", fileName: "cardio-debug.txt")
        }
        return vc
    }

    func updateUIViewController(_ vc: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let parent: MailComposer
        init(_ parent: MailComposer) { self.parent = parent }
        func mailComposeController(_ controller: MFMailComposeViewController,
                                   didFinishWith result: MFMailComposeResult, error: Error?) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - Debug report

enum DebugReport {
    static func build(store: CardStore) -> String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        let os = UIDevice.current.systemVersion
        let model = deviceModel()
        let formats = Dictionary(grouping: store.cards, by: { $0.format })
            .map { "\($0.key): \($0.value.count)" }.sorted().joined(separator: ", ")
        let backups = store.cards.filter { $0.hasBackup }.count

        var lines: [String] = []
        lines.append("Cardio Reborn debug report")
        lines.append("App version: \(version) (\(build))")
        lines.append("iOS: \(os)")
        lines.append("Device: \(model)")
        lines.append("Cards detected: \(store.cards.count)")
        lines.append("Formats: \(formats.isEmpty ? "none" : formats)")
        lines.append("Cards with backup: \(backups)")
        lines.append("")
        lines.append("Recent activity:")
        lines.append(contentsOf: store.log.suffix(20))
        return lines.joined(separator: "\n")
    }

    static func deviceModel() -> String {
        var sys = utsname()
        uname(&sys)
        let mirror = Mirror(reflecting: sys.machine)
        let id = mirror.children.reduce(into: "") { acc, el in
            if let v = el.value as? Int8, v != 0 { acc.append(Character(UnicodeScalar(UInt8(v)))) }
        }
        return id.isEmpty ? "unknown" : id
    }
}
