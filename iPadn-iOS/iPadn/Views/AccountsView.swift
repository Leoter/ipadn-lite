import SwiftUI

/// App Store-style account page: profile header, accounts, settings.
struct AccountsView: View {
    @EnvironmentObject private var store: ToolStore

    var body: some View {
        AccountsListContent(store: store)
            .overlay { AccountRemovingOverlay(store: store) }
    }
}

/// SideStoreLite-inspired unified Hub ("我的"): Apple account hero card,
/// quick-access 2x2 tool grid (including Purchased apps & Native Install),
/// Pro-mode decryption shortcut, and airy card-based settings rows.
private struct AccountsListContent: View {
    @ObservedObject var store: ToolStore
    @EnvironmentObject private var apple: AppleService
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var deleting: AppleAccount?
    @State private var signingOut = false
    @State private var headerAway = false
    @State private var showAccountSwitcher = false

    private var installModeLabel: String {
        if store.settings.nativeInstallation && NativeInstaller.isAvailable { return "原生安装" }
        if store.settings.automaticInstallation { return "一键安装" }
        if store.settings.localInstallation { return "本机证书" }
        return "代理服务"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                BrandHeading(
                    eyebrow: "IPADN / HUB",
                    title: "我的",
                    subtitle: "账号、已购与本机安装。"
                )
                .onScrolledUnderBar { headerAway = $0 }

                if let error = apple.accountStorageError {
                    InlineIssue(message: error)
                        .padding(16)
                        .liteCard(cornerRadius: 20)
                }

                accountHeroCard

                // 2x2 core quick-access grid
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    NavigationLink(value: AccountRoute.purchased) {
                        HubGridTile(
                            symbol: "bag.fill",
                            tint: AppTheme.accent,
                            title: "已购项目",
                            detail: apple.active == nil
                                ? "登录后同步历史"
                                : (store.owned.isEmpty ? "同步与下架找回" : "\(store.owned.count) 个已购应用")
                        )
                    }
                    .buttonStyle(HubCardButtonStyle())
                    .accessibilityIdentifier("accounts.purchased")

                    NavigationLink(value: AccountRoute.installation) {
                        HubGridTile(
                            symbol: "arrow.down.app.fill",
                            tint: AppTheme.cyber,
                            title: "安装方式",
                            detail: installModeLabel
                        )
                    }
                    .buttonStyle(HubCardButtonStyle())
                    .accessibilityIdentifier("accounts.installation")

                    if InstalledAppsView.isSupported {
                        NavigationLink(value: AccountRoute.installedApps) {
                            HubGridTile(
                                symbol: "iphone",
                                tint: AppTheme.accent,
                                title: "本机应用",
                                detail: "查看与检查更新"
                            )
                        }
                        .buttonStyle(HubCardButtonStyle())
                        .accessibilityIdentifier("accounts.installed-apps")

                        NavigationLink(value: AccountRoute.wifiTransfer) {
                            HubGridTile(
                                symbol: "wifi",
                                tint: AppTheme.cyber,
                                title: "Wi‑Fi 传输",
                                detail: "电脑浏览器下载"
                            )
                        }
                        .buttonStyle(HubCardButtonStyle())
                        .accessibilityIdentifier("account.wifi-transfer")
                    }
                }

                // Pro mode decryption card
                if store.settings.proMode {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("专业工具")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.muted)
                            .padding(.leading, 4)

                        NavigationLink(value: AccountRoute.packages) {
                            HubSettingRow(
                                symbol: "shippingbox.fill",
                                tint: AppTheme.accent,
                                title: "应用包与 FairPlay 解密",
                                detail: "浏览 IPA 内容、对比与本机解密导出"
                            )
                        }
                        .buttonStyle(HubCardButtonStyle())
                        .accessibilityIdentifier("accounts.packages")

                        NavigationLink(value: AccountRoute.credentials) {
                            HubSettingRow(
                                symbol: "key.fill",
                                tint: AppTheme.cyber,
                                title: "账号令牌与设备标识",
                                detail: "查看会话令牌与自定义 GUID"
                            )
                        }
                        .buttonStyle(HubCardButtonStyle())
                        .accessibilityIdentifier("accounts.credentials")
                    }
                }

                // Direct card-based settings rows (SideStoreLite aesthetic)
                VStack(alignment: .leading, spacing: 10) {
                    Text("设置与维护")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.muted)
                        .padding(.leading, 4)

                    NavigationLink(value: AccountRoute.settings(.downloads)) {
                        HubSettingRow(symbol: "arrow.down.circle.fill", tint: AppTheme.accent,
                                      title: "下载与通知", detail: "并发数、仅 Wi‑Fi 与自动安装")
                    }
                    .buttonStyle(HubCardButtonStyle())

                    NavigationLink(value: AccountRoute.settings(.sources)) {
                        HubSettingRow(symbol: "clock.arrow.circlepath", tint: AppTheme.cyber,
                                      title: "历史版本来源", detail: "已启用 \(store.settings.versionSources.filter(\.enabled).count) 个版本接口")
                    }
                    .buttonStyle(HubCardButtonStyle())

                    NavigationLink(value: AccountRoute.storage) {
                        HubSettingRow(symbol: "internaldrive.fill", tint: AppTheme.accent,
                                      title: "存储空间", detail: "清理旧版本安装包与缓存")
                    }
                    .buttonStyle(HubCardButtonStyle())

                    NavigationLink(value: AccountRoute.settings(.appearance)) {
                        HubSettingRow(symbol: "paintbrush.fill", tint: AppTheme.cyber,
                                      title: "外观与地区", detail: "深浅色、\(store.settings.searchRegions.count) 个商店地区与翻译")
                    }
                    .buttonStyle(HubCardButtonStyle())

                    NavigationLink(value: AccountRoute.settings(.lock)) {
                        HubSettingRow(symbol: "lock.fill", tint: AppTheme.accent,
                                      title: "应用锁", detail: store.settings.appLock ? "已开启生物识别保护" : "使用面容 / 密码锁定应用")
                    }
                    .buttonStyle(HubCardButtonStyle())

                    NavigationLink(value: AccountRoute.settings(.maintenance)) {
                        HubSettingRow(symbol: "wrench.and.screwdriver.fill", tint: AppTheme.cyber,
                                      title: "备份与诊断", detail: "加密导出账号设置与脱敏日志")
                    }
                    .buttonStyle(HubCardButtonStyle())

                    // Quick Pro-mode toggle card
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(AppTheme.accent.opacity(0.14))
                            Image(systemName: "slider.horizontal.3")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(AppTheme.accent)
                        }
                        .frame(width: 42, height: 42)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("专业模式")
                                .font(.headline)
                                .foregroundStyle(AppTheme.ink)
                            Text("解锁应用包浏览、设备标识与本机解密")
                                .font(.caption)
                                .foregroundStyle(AppTheme.muted)
                        }
                        Spacer(minLength: 8)
                        Toggle("", isOn: $store.settings.proMode)
                            .labelsHidden()
                    }
                    .padding(16)
                    .liteCard(cornerRadius: 20)
                    .accessibilityIdentifier("accounts.pro-mode")

                    NavigationLink(value: AccountRoute.settings(.root)) {
                        HubSettingRow(symbol: "gearshape.fill", tint: AppTheme.muted,
                                      title: "全部设置与关于", detail: "iPadn v\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "2.3.5") · 精简自签定制版")
                    }
                    .buttonStyle(HubCardButtonStyle())
                    .accessibilityIdentifier("accounts.settings")
                }

                Text("少一点干扰，多一点顺手。")
                    .font(.caption)
                    .foregroundStyle(AppTheme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 28)
        }
        .background(AppTheme.canvas.ignoresSafeArea())
        .animation(UX.motion(reduceMotion), value: apple.accounts.map(\.id))
        .animation(UX.motion(reduceMotion), value: store.settings.proMode)
        .rootTabBar("我的", headerScrolledAway: headerAway)
        .actionConfirmation(isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            title: "移除账号？", message: removalMessage, confirmTitle: "移除账号") {
            guard let id = deleting?.id else { return }
            Task {
                do { try await store.deleteAccount(id); store.infoMessage = AppText.text("已移除账号") }
                catch { store.errorMessage = error.localizedDescription }
            }
            deleting = nil
        }
    }

    @ViewBuilder
    private var accountHeroCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let account = apple.active {
                HStack(spacing: 14) {
                    AccountAvatar(account: account, size: 56)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(account.name.isEmpty ? account.id : account.name)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(AppTheme.ink)
                            .lineLimit(1)
                        Text(account.id)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.muted)
                            .lineLimit(1)
                        if let country = StoreService.country(forStorefront: account.storeFront) {
                            Text("商店地区：\(country)")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .foregroundStyle(AppTheme.accent)
                                .background(AppTheme.accent.opacity(0.14), in: Capsule())
                        }
                    }
                    Spacer(minLength: 4)
                    if apple.accounts.count > 1 {
                        Button {
                            withAnimation(UX.motion(reduceMotion)) { showAccountSwitcher.toggle() }
                            UX.feedback()
                        } label: {
                            Image(systemName: showAccountSwitcher ? "chevron.up" : "chevron.down")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(AppTheme.accent)
                                .frame(width: 36, height: 36)
                                .background(AppTheme.surface.opacity(0.8), in: Circle())
                        }
                        .accessibilityLabel("切换账号")
                    }
                }

                if showAccountSwitcher || apple.accounts.contains(where: \.needsReauthentication) {
                    VStack(spacing: 8) {
                        ForEach(apple.accounts) { item in
                            let isActive = !item.needsReauthentication && item.id == apple.activeID
                            HStack(spacing: 10) {
                                Button {
                                    if item.needsReauthentication {
                                        store.accountNav.push(.reauthenticate(item.id))
                                    } else if apple.activeID != item.id {
                                        apple.select(item.id)
                                    }
                                    UX.feedback()
                                } label: {
                                    HStack(spacing: 10) {
                                        AccountAvatar(account: item, size: 32)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.name.isEmpty ? item.id : item.name)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(AppTheme.ink)
                                                .lineLimit(1)
                                            if item.needsReauthentication {
                                                Text("需重新登录")
                                                    .font(.caption2)
                                                    .foregroundStyle(.orange)
                                            } else if !item.name.isEmpty {
                                                Text(item.id)
                                                    .font(.caption2)
                                                    .foregroundStyle(AppTheme.muted)
                                                    .lineLimit(1)
                                            }
                                        }
                                        Spacer(minLength: 4)
                                        if isActive {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(AppTheme.accent)
                                        }
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    deleting = item
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.red.opacity(0.85))
                                        .frame(width: 32, height: 32)
                                        .background(Color.red.opacity(0.1), in: Circle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("移除 \(item.id)")
                            }
                            .padding(.horizontal, 12).padding(.vertical, 10)
                            .background(AppTheme.surface.opacity(0.85), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }

                HStack(spacing: 10) {
                    NavigationLink(value: AccountRoute.login) {
                        Label("添加账号", systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.accent)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(AppTheme.surface.opacity(0.88), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(HubCardButtonStyle())

                    Button {
                        signingOut = true
                    } label: {
                        Label("退出登录", systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(HubCardButtonStyle())
                    .actionConfirmation(isPresented: $signingOut, title: "退出当前账号？",
                                        message: "账号仍会保留，可随时切换回来。", confirmTitle: "退出登录") {
                        apple.select(nil)
                    }
                }
            } else {
                HStack(spacing: 14) {
                    ZStack {
                        Circle().fill(AppTheme.accent.opacity(0.18))
                        Image(systemName: "person.fill")
                            .font(.title2)
                            .foregroundStyle(AppTheme.accent)
                    }
                    .frame(width: 54, height: 54)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("登录 Apple 账号")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(AppTheme.ink)
                        Text("同步已购记录，下载正式版与历史版本")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.muted)
                    }
                }

                if !apple.accounts.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(apple.accounts) { item in
                            Button {
                                if item.needsReauthentication {
                                    store.accountNav.push(.reauthenticate(item.id))
                                } else {
                                    apple.select(item.id)
                                }
                                UX.feedback()
                            } label: {
                                HStack(spacing: 10) {
                                    AccountAvatar(account: item, size: 30)
                                    Text(item.name.isEmpty ? item.id : item.name)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(AppTheme.ink)
                                    Spacer()
                                    Text(item.needsReauthentication ? "重新登录" : "一键切回")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(item.needsReauthentication ? .orange : AppTheme.accent)
                                }
                                .padding(.horizontal, 12).padding(.vertical, 10)
                                .background(AppTheme.surface.opacity(0.85), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                NavigationLink(value: AccountRoute.login) {
                    Label("立即登录", systemImage: "arrow.right")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(HubCardButtonStyle())
            }
        }
        .padding(20)
        .liteHeroCard(cornerRadius: 24)
    }

    private var removalMessage: LocalizedStringKey {
        let id = deleting?.id ?? ""
        return deleting?.id == apple.activeID
            ? "\(id)\n这是当前下载账号，移除后将退出登录。\n已下载的安装包会保留。"
            : "\(id)\n已下载的安装包会保留。"
    }
}

private struct HubGridTile: View {
    let symbol: String
    let tint: Color
    let title: LocalizedStringKey
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(tint.opacity(0.15))
                Image(systemName: symbol)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(AppTheme.muted)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .liteCard(cornerRadius: 20)
    }
}

private struct HubSettingRow: View {
    let symbol: String
    let tint: Color
    let title: LocalizedStringKey
    let detail: String

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(tint.opacity(0.14))
                Image(systemName: symbol)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 42, height: 42)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(AppTheme.muted)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.muted.opacity(0.75))
        }
        .padding(16)
        .liteCard(cornerRadius: 20)
    }
}

private struct HubCardButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

private struct AccountRemovingOverlay: View {
    @ObservedObject var store: ToolStore

    var body: some View {
        if store.accountRemoving != nil {
            ZStack {
                Color.black.opacity(0.2).ignoresSafeArea()
                ProgressView("正在移除账号…")
                    .padding(20)
                    .liteCard(cornerRadius: 18)
                    .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
            }
        }
    }
}

/// Step 2 of Apple sign-in: a dedicated two-factor page with six digit boxes.
/// Submits automatically once six digits are entered.
struct VerificationStep: View {
    let account: String
    @Binding var code: String
    let busy: Bool
    let issue: String?
    var submitTitle = AppText.text("验证")
    /// False while iPadn is still asking Apple to send a code.
    var sent = true
    /// Asks Apple to send a new code; nil hides the button.
    var resend: (() -> Void)? = nil
    let submit: () -> Void
    var changeAccount: (() -> Void)? = nil
    @State private var showingHelp = false
    @State private var resendAvailableAt = Date().addingTimeInterval(30)
    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "lock.shield.fill").font(.system(size: 56)).foregroundStyle(.tint)
                .padding(.top, 12).accessibilityHidden(true)
            Text("双重认证").font(.title.weight(.bold))
            Text(sent ? "如“\(account)”的账号和密码正确，受信任设备会收到登录请求；在设备上点按「允许」后请输入显示的 6 位验证码。若未收到提示，请核对账号密码或在系统设置中手动获取验证码。"
                 : "正在请求 Apple 向“\(account)”的受信任设备发送验证码…")
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            VerificationCodeField(code: $code, disabled: busy) { _ in submit() }
                .padding(.vertical, 6)
            if busy {
                HStack(spacing: 8) { ProgressView(); Text("正在验证…").font(.subheadline).foregroundStyle(.secondary) }
            } else if let issue {
                Text(issue).font(.footnote).foregroundStyle(.red).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button(action: submit) { Text(submitTitle).frame(maxWidth: .infinity) }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(busy || code.count != 6)
                .accessibilityIdentifier("apple.verification.submit")
            if let resend {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let wait = Int(resendAvailableAt.timeIntervalSince(context.date).rounded(.up))
                    Button(wait > 0 ? "重新发送验证码（\(wait) 秒）" : "重新发送验证码") {
                        resendAvailableAt = Date().addingTimeInterval(30)
                        resend()
                    }
                    .font(.subheadline).disabled(busy || !sent || wait > 0)
                    .accessibilityIdentifier("apple.verification.resend")
                }
            }
            Button("没有收到验证码？") { showingHelp = true }.font(.subheadline)
            if let changeAccount {
                Button("修改账号或密码", action: changeAccount).font(.subheadline).disabled(busy)
            }
        }
        .alert("获取验证码", isPresented: $showingHelp) {
            Button("好", role: .cancel) { }
        } message: {
            Text("验证码只会发到登录了这个 Apple 账户的 iPhone、iPad 或 Mac，不会发短信。\n1. 在那台设备上出现「Apple 账户登录请求」时点按「允许」。\n2. 没有出现时，可以在那台设备的「设置 › [你的姓名] › 登录与安全 › 获取验证码」中获取，同样可以用来验证。\n3. 仍然没有收到，点按「重新发送验证码」。频繁请求时 Apple 可能会暂时不发送，请稍候再试。\n\n获取免费应用时也需要验证，是因为 Apple 账户要求免费下载输入密码。可以在登录了该账户的设备上打开「设置 › 媒体与购买项目 › 密码设置」，关闭「免费下载」的「需要密码」（使用面容 ID 购买时没有这个选项）。")
        }
    }
}

/// Step 1 of Apple sign-in, App Store style.
struct LoginView: View {
    let initialAccountID: String?
    let onSignedIn: (() -> Void)?
    init(initialAccountID: String? = nil, onSignedIn: (() -> Void)? = nil) {
        self.initialAccountID = initialAccountID
        self.onSignedIn = onSignedIn
        _email = State(initialValue: initialAccountID ?? "")
    }
    @EnvironmentObject private var store: ToolStore
    @EnvironmentObject private var apple: AppleService
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var password = ""
    @State private var code = ""
    @State private var busy = false
    @State private var verifying = false
    @State private var failure: String?
    @State private var loginTask: Task<Void, Never>?
    @FocusState private var focus: Field?
    private enum Field { case email, password }
    private var canSubmit: Bool {
        !busy && !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !password.isEmpty && (!verifying || code.count == 6)
    }
    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                if verifying {
                    VerificationStep(account: email.trimmingCharacters(in: .whitespacesAndNewlines), code: $code,
                                     busy: busy, issue: failure, submitTitle: AppText.text("验证并登录"), resend: resendCode, submit: submit,
                                     changeAccount: { verifying = false; code = ""; failure = nil; focus = .password })
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                } else {
                    credentials.transition(.move(edge: .leading).combined(with: .opacity))
                }
            }
            .animation(.compatibleSnappy, value: verifying)
            .frame(maxWidth: 460).padding(.horizontal, 24).padding(.vertical, 20)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("").navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(busy)
        .toolbar {
            if busy { ToolbarItem(placement: .compatibleTopBarTrailing) { Button("取消") { loginTask?.cancel() } } }
        }
        .onDisappear { loginTask?.cancel() }
    }

    private var credentials: some View {
        VStack(spacing: 22) {
            VStack(spacing: 10) {
                Image(systemName: "person.crop.circle.fill").font(.system(size: 64)).foregroundStyle(.tint)
                    .accessibilityHidden(true)
                Text(initialAccountID == nil ? "登录 Apple 账户" : "重新登录").font(.title.weight(.bold))
                Text(initialAccountID == nil ? "用于同步已购项目和下载你拥有许可的应用。"
                     : "当前登录已失效，请输入此账号现在使用的密码。")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }.padding(.top, 12)
            VStack(spacing: 0) {
                TextField("邮箱或电话号码", text: $email)
                    .textContentType(.username).keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .focused($focus, equals: .email).submitLabel(.next).onSubmit { focus = .password }
                    .padding(.horizontal, 16).frame(minHeight: 50)
                Divider().padding(.leading, 16)
                SecureField("密码", text: $password).textContentType(.password)
                    .focused($focus, equals: .password).submitLabel(.go)
                    .onSubmit { if canSubmit { submit() } }
                    .padding(.horizontal, 16).frame(minHeight: 50)
            }
            .disabled(busy)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            if let failure {
                Label(failure, systemImage: "exclamationmark.circle.fill").font(.footnote).foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button(action: submit) {
                HStack(spacing: 8) {
                    if busy { ProgressView().tint(UX.onAccent) }
                    Text(busy ? "正在登录…" : "继续")
                }.frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle()).disabled(!canSubmit)
            Label("你的账号信息仅保存在这台设备上。", systemImage: "lock.fill")
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .onAppear { if email.isEmpty { focus = .email } else if password.isEmpty { focus = .password } }
    }

    /// Signing in again without a code makes Apple send a new one.
    private func resendCode() {
        guard !busy else { return }
        busy = true; failure = nil; code = ""
        loginTask = Task {
            defer { busy = false; loginTask = nil }
            do {
                try await apple.login(email: email, password: password, code: "", useCache: store.settings.useSignerCache)
                // Signed in without a code this time.
                password = ""; UX.success(); onSignedIn?(); dismiss()
            } catch AppleLoginError.verificationRequired {
                failure = nil
            } catch is CancellationError {
            } catch { failure = error.localizedDescription }
        }
    }

    private func submit() {
        guard canSubmit else { return }
        focus = nil; busy = true; failure = nil
        loginTask = Task {
            defer { busy = false; loginTask = nil }
            do {
                try await apple.login(email: email, password: password, code: verifying ? code : "", useCache: store.settings.useSignerCache)
                password = ""; code = ""; UX.success(); onSignedIn?(); dismiss()
            } catch AppleLoginError.verificationRequired {
                verifying = true; code = ""
            } catch is CancellationError {
                failure = AppText.text("登录已取消，可以重新尝试。")
            } catch {
                failure = error.localizedDescription
                code = ""
            }
        }
    }
}

/// Re-verification of the current account (no password), same two-factor page.
struct ExistingAccountVerificationView: View {
    /// When Apple last signed in without a code here. Asked again soon after,
    /// signing in silently evidently did not satisfy Apple: stop and ask for a code.
    @MainActor private static var lastSilentSignIn: Date?
    @EnvironmentObject private var store: ToolStore
    @EnvironmentObject private var apple: AppleService
    @Environment(\.dismiss) private var dismiss
    let accountID: String
    let onVerified: () -> Void
    @State private var code = ""
    @State private var busy = false
    @State private var issue: String?
    @State private var sent = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VerificationStep(account: accountID, code: $code, busy: busy, issue: issue,
                                 submitTitle: AppText.text("验证并继续"), sent: sent, resend: requestCode, submit: verify)
                    .frame(maxWidth: 460).padding(24).frame(maxWidth: .infinity)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() }.disabled(busy) }
            }
            .task { requestCode() }
        }
    }

    /// Makes Apple send the code this page asks for. If Apple signs in without
    /// one, the action that needed verification simply continues.
    private func requestCode() {
        guard !busy else { return }
        busy = true; issue = nil; sent = false
        Task {
            defer { busy = false }
            do {
                if try await apple.requestVerificationCode(expectedID: accountID, useCache: store.settings.useSignerCache) {
                    sent = true
                } else if let last = Self.lastSilentSignIn, Date().timeIntervalSince(last) < 60 {
                    // Signed in, yet the store still wants verification: only a code helps.
                    Self.lastSilentSignIn = nil
                    sent = true
                    issue = AppText.text("Apple 仍要求验证此账号。请在登录了该账户的设备上打开「设置 › [你的姓名] › 登录与安全 › 获取验证码」，输入显示的验证码。")
                } else {
                    Self.lastSilentSignIn = Date()
                    UX.success(); onVerified(); dismiss()
                }
            } catch is CancellationError {
                issue = AppText.text("请求已取消，可以点按「重新发送验证码」"); sent = true
            } catch {
                issue = error.localizedDescription; sent = true
            }
        }
    }

    private func verify() {
        guard !busy, code.count == 6 else { return }
        busy = true; issue = nil
        Task {
            defer { busy = false }
            do {
                try await apple.verifyCurrentAccount(code: code, expectedID: accountID, useCache: store.settings.useSignerCache)
                code = ""; UX.success()
                onVerified()
                dismiss()
            } catch is CancellationError {
                issue = AppText.text("验证已取消，请重试")
            } catch {
                issue = error.localizedDescription
                code = ""
            }
        }
    }
}
