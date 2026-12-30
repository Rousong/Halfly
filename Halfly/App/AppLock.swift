import LocalAuthentication
import SwiftUI

@MainActor @Observable
final class AppLock {
    private(set) var enabled = UserDefaults.standard.bool(forKey: "appLock")
    private(set) var busy = false
    var problem: String?
    private var locked = true
    private var shield: UIWindow?
    private var context: LAContext?

    func setEnabled(_ value: Bool) async {
        guard value != enabled, !busy else { return }
        let reason = value ? "验证身份以开启合记应用锁" : "验证身份以关闭合记应用锁"
        guard await verify(reason, requireBiometrics: value) else { return }
        enabled = value
        locked = false
        hideShield()
        UserDefaults.standard.set(value, forKey: "appLock")
    }

    private func verify(_ reason: String, requireBiometrics: Bool = false) async -> Bool {
        guard !busy else { return false }
        problem = nil
        let auth = LAContext()
        let policy: LAPolicy = requireBiometrics ? .deviceOwnerAuthenticationWithBiometrics : .deviceOwnerAuthentication
        guard auth.canEvaluatePolicy(policy, error: nil) else {
            problem = "请先在系统设置中配置设备密码和面容 ID 或触控 ID，并允许合记使用。"
            return false
        }
        busy = true
        context = auth
        defer { busy = false; context = nil }
        do {
            let passed = try await auth.evaluatePolicy(policy, localizedReason: reason)
            return passed && context === auth
        } catch {
            if let error = error as? LAError, [.userCancel, .appCancel, .systemCancel].contains(error.code) {
                return false
            }
            problem = "身份验证未通过，请重试。"
            return false
        }
    }

    // 独立遮罩同时覆盖编辑弹窗和任务切换预览，保留尚未保存的表单。
    func update(_ phase: ScenePhase, scheme: ColorScheme?, theme: Theme) {
        if phase == .background {
            context?.invalidate()
            context = nil
            locked = true
        }
        if !enabled || (phase == .active && !locked) {
            hideShield()
            return
        }
        guard shield == nil,
              let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
        let window = UIWindow(windowScene: scene)
        window.windowLevel = .alert + 1
        window.rootViewController = UIHostingController(rootView:
            LockScreen(lock: self).environment(\.theme, theme).preferredColorScheme(scheme)
        )
        shield = window
        window.makeKeyAndVisible()
    }

    func unlock() async {
        guard locked, await verify("解锁合记，查看账本") else { return }
        locked = false
        hideShield()
    }

    private func hideShield() {
        shield?.isHidden = true
        shield = nil
    }
}

private struct LockScreen: View {
    let lock: AppLock

    var body: some View {
        VStack(spacing: 22) {
            Image(UIApplication.shared.alternateIconName == "MintIcon" ? "MintSmile" : "Smile")
                .resizable().frame(width: 78, height: 78)
                .clipShape(RoundedRectangle(cornerRadius: 20))
            Text("合记已锁定").font(.title2.bold())
            if let problem = lock.problem {
                Text(problem).font(.footnote).foregroundStyle(.secondary)
            }
            Button { Task { await lock.unlock() } } label: {
                Label("解锁合记", systemImage: "lock.open.fill")
            }.buttonStyle(MainButton()).disabled(lock.busy)
        }
        .padding(40).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.paper.ignoresSafeArea())
    }
}
