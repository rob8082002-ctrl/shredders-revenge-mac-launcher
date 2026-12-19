import AppKit
import SwiftUI
import UniformTypeIdentifiers

@main
struct ShreddersRevengeBuilder: App {
    var body: some Scene {
        Window("Shredder’s Revenge Mac Launcher", id: "launcher") {
            LauncherView()
        }
        .windowResizability(.contentMinSize)
    }
}

struct LauncherView: View {
    @AppStorage("steamGameFolder") private var gameFolder = ""
    @AppStorage("shellshockFolder") private var shellshockFolder = ""
    @AppStorage("builtAppPath") private var builtAppPath = ""
    @State private var busy = false
    @State private var importIsValid = false
    @State private var status = "Choose the folder containing your supported Steam game files."
    @State private var logURL: URL?

    private var readyToPlay: Bool {
        !builtAppPath.isEmpty && FileManager.default.isExecutableFile(
            atPath: builtAppPath + "/Contents/MacOS/launcher"
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Shredder’s Revenge").font(.largeTitle.bold())
                Text(versionLabel).foregroundStyle(.secondary)
            }
            GroupBox("Import") {
                VStack(alignment: .leading, spacing: 12) {
                    folderRow("Steam game files", gameFolder, fallback: "Choose the supported base depot") {
                        chooseFolder(isDLC: false)
                    }
                    Divider()
                    folderRow("Dimension Shellshock", shellshockFolder, fallback: "Use assets already in the base folder, if present") {
                        chooseFolder(isDLC: true)
                    }
                    if !shellshockFolder.isEmpty {
                        Button("Use base folder for Shellshock") {
                            shellshockFolder = ""
                            validateSelection()
                        }
                    }
                    Divider()
                    Text("Radical Reptiles").font(.headline)
                    Text("Character data comes with the supported base files. Steam checks ownership of both DLCs when you play.")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .disabled(busy)
            }

            HStack {
                Button("Build App…", action: chooseOutput)
                    .disabled(busy || !importIsValid)
                    .keyboardShortcut(.defaultAction)
                Button("Play", action: play)
                    .disabled(busy || !readyToPlay)
                Spacer()
                if let logURL {
                    Button("Open Build Log") { NSWorkspace.shared.open(logURL) }
                }
            }
            if busy {
                ProgressView().controlSize(.small)
            }
            Text(status).textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(24)
        .frame(minWidth: 600, minHeight: 455)
        .onAppear {
            if !gameFolder.isEmpty && !busy {
                runBuilder(["--validate", gameFolder] + optionalDepotArguments, output: nil)
            }
        }
    }

    private var versionLabel: String {
        let bundle = Bundle.main
        let gameVersion = bundle.object(forInfoDictionaryKey: "SupportedSteamGameVersion") as? String ?? "Unknown"
        let launcherVersion = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown"
        let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "Unknown"
        return "Game \(gameVersion) · Launcher \(launcherVersion) · Build \(build)"
    }

    private func folderRow(_ title: String, _ path: String, fallback: String, action: @escaping () -> Void) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(path.isEmpty ? fallback : path)
                    .lineLimit(2).truncationMode(.middle)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            Spacer()
            Button("Choose Folder…", action: action)
                .accessibilityLabel("Choose \(title) folder")
        }
    }

    private func chooseFolder(isDLC: Bool) {
        let picker = NSOpenPanel()
        picker.canChooseFiles = false
        picker.canChooseDirectories = true
        picker.allowsMultipleSelection = false
        picker.prompt = "Import"
        picker.message = isDLC ? "Choose the Dimension Shellshock depot folder." : "Choose the folder containing TMNT.exe."
        guard picker.runModal() == .OK, let folder = picker.url else { return }
        if isDLC {
            shellshockFolder = folder.path
        } else {
            gameFolder = folder.path
        }
        validateSelection()
    }

    private var optionalDepotArguments: [String] {
        shellshockFolder.isEmpty ? [] : [shellshockFolder]
    }

    private func validateSelection() {
        builtAppPath = ""
        importIsValid = false
        guard !gameFolder.isEmpty else {
            status = "Choose the Steam game folder to validate the import."
            return
        }
        runBuilder(["--validate", gameFolder] + optionalDepotArguments, output: nil)
    }

    private func chooseOutput() {
        let picker = NSSavePanel()
        picker.allowedContentTypes = [.applicationBundle]
        picker.canCreateDirectories = true
        picker.nameFieldStringValue = "Shredders Revenge.app"
        picker.message = "Choose a new location outside the imported folders. The generated app contains your local game files."
        guard picker.runModal() == .OK, let output = picker.url else { return }
        if FileManager.default.fileExists(atPath: output.path) {
            status = "Choose a new name or folder. Existing apps are preserved."
            return
        }
        runBuilder([gameFolder, output.path] + optionalDepotArguments, output: output)
    }

    private func play() {
        let steam = NSRunningApplication.runningApplications(withBundleIdentifier: "com.valvesoftware.steam")
        guard !steam.isEmpty else {
            status = "Open Steam and sign in with the account that owns the game and DLC, then click Play."
            return
        }
        NSWorkspace.shared.openApplication(
            at: URL(fileURLWithPath: builtAppPath),
            configuration: NSWorkspace.OpenConfiguration()
        ) { _, error in
            DispatchQueue.main.async {
                status = error.map { "Could not open the game: \($0.localizedDescription)" } ?? "Game opened."
            }
        }
    }

    private func runBuilder(_ args: [String], output: URL?) {
        guard let script = Bundle.main.url(forResource: "build", withExtension: "sh") else {
            status = "The launcher bundle is missing build.sh. Rebuild the launcher from source."
            return
        }
        let fm = FileManager.default
        let log: URL
        do {
            let directory = try fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                       appropriateFor: nil, create: true)
                .appendingPathComponent("Shredders Revenge Mac Launcher", isDirectory: true)
            try fm.createDirectory(at: directory, withIntermediateDirectories: true)
            log = directory.appendingPathComponent(output == nil ? "import.log" : "build.log")
            try Data().write(to: log, options: .atomic)
        } catch {
            status = "Could not create the log: \(error.localizedDescription)"
            return
        }
        logURL = log
        busy = true
        status = output == nil ? "Checking your Steam files…" : "Building the game. The first build downloads and compiles dependencies."

        DispatchQueue.global(qos: .userInitiated).async {
            let result: String
            var succeeded = false
            do {
                let handle = try FileHandle(forWritingTo: log)
                defer { try? handle.close() }
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/bin/bash")
                process.arguments = [script.path] + args
                process.currentDirectoryURL = script.deletingLastPathComponent()
                var environment = ProcessInfo.processInfo.environment
                environment["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
                if let output {
                    environment["TMPDIR"] = output.deletingLastPathComponent().path
                }
                process.environment = environment
                process.standardOutput = handle
                process.standardError = handle
                try process.run()
                process.waitUntilExit()
                succeeded = process.terminationStatus == 0
                if succeeded, let output {
                    result = "Build complete. Sign in to Steam, then click Play.\n\(output.path)"
                } else {
                    let text = (try? String(contentsOf: log, encoding: .utf8)) ?? ""
                    let tail = text.split(whereSeparator: \.isNewline).suffix(4).joined(separator: "\n")
                    result = succeeded ? tail : "Operation failed (exit \(process.terminationStatus)). Check the log.\n\(tail)"
                }
            } catch {
                result = "Could not start the builder: \(error.localizedDescription)"
            }
            let built = succeeded ? output?.path : nil
            let validated = succeeded
            DispatchQueue.main.async {
                if output == nil { importIsValid = validated }
                if let built {
                    builtAppPath = built
                }
                status = result
                busy = false
            }
        }
    }
}
