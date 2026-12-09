import AppKit
import Foundation

let bundle = Bundle.main
let fileManager = FileManager.default
let chromeURL = URL(fileURLWithPath: "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")

func showLaunchError(_ message: String) -> Never {
    let application = NSApplication.shared
    application.setActivationPolicy(.accessory)
    application.activate()

    let alert = NSAlert()
    let name = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Chrome"
    alert.messageText = "无法打开\(name)"
    alert.informativeText = message
    alert.alertStyle = .critical
    alert.addButton(withTitle: "好")
    alert.runModal()
    exit(EXIT_FAILURE)
}

func seedPreference(resource: String, destination: URL) throws {
    guard !fileManager.fileExists(atPath: destination.path) else { return }
    guard let template = bundle.url(forResource: resource, withExtension: "json") else {
        throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: resource])
    }

    do {
        try fileManager.copyItem(at: template, to: destination)
    } catch CocoaError.fileWriteFileExists {
        // A concurrent launch already created the destination.
    }
}

guard let directory = bundle.object(forInfoDictionaryKey: "ChromeAccountDirectory") as? String,
      ["Account 1", "Account 2", "Secure Account"].contains(directory),
      let proxyPort = bundle.object(forInfoDictionaryKey: "ChromeAccountProxyPort") as? Int,
      (1024...65535).contains(proxyPort) else {
    showLaunchError("浏览器的数据目录或专用代理端口未配置。")
}

guard fileManager.isExecutableFile(atPath: chromeURL.path) else {
    showLaunchError("请在“应用程序”中安装 Google Chrome。")
}

let secureMode = bundle.object(forInfoDictionaryKey: "ChromeSecureMode") as? Bool ?? false
let profile = fileManager.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/Chrome Accounts", isDirectory: true)
    .appendingPathComponent(directory, isDirectory: true)

var arguments = [
    "--user-data-dir=\(profile.path)",
    "--no-first-run",
    "--no-default-browser-check",
    "--proxy-server=socks5://127.0.0.1:\(proxyPort)",
    "--proxy-bypass-list=<-loopback>",
    "--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1",
    "--disable-quic",
    "--force-webrtc-ip-handling-policy=disable_non_proxied_udp",
]

if secureMode {
    arguments += ["--profile-directory=Default", "--incognito", "--disable-extensions"]
} else if CommandLine.arguments.dropFirst().contains("--restore-last-session") {
    arguments.append("--restore-last-session")
}

do {
    try fileManager.createDirectory(at: profile, withIntermediateDirectories: true)
    if secureMode {
        let defaultProfile = profile.appendingPathComponent("Default", isDirectory: true)
        try fileManager.createDirectory(at: defaultProfile, withIntermediateDirectories: true)
        try seedPreference(resource: "SecureLocalState", destination: profile.appendingPathComponent("Local State"))
        try seedPreference(resource: "SecurePreferences", destination: defaultProfile.appendingPathComponent("Preferences"))
    }

    let chrome = Process()
    chrome.executableURL = chromeURL
    chrome.arguments = arguments
    try chrome.run()
} catch {
    showLaunchError(error.localizedDescription)
}
