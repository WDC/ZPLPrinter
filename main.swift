import Cocoa
import Foundation

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow?
    var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        print("App launched")
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "printer", accessibilityDescription: "ZPL Printer")
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Configure Printers...", action: #selector(showSettings), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem?.menu = menu

        print("Setup complete")
    }

    func application(_ sender: NSApplication, openFile filename: String) -> Bool {
        print("Opening file: \(filename)")
        DispatchQueue.main.async {
            self.sendZPLFile(filename)
        }
        return true
    }

    func application(_ sender: NSApplication, openFiles filenames: [String]) {
        print("Opening files: \(filenames)")
        DispatchQueue.main.async {
            for filename in filenames {
                self.sendZPLFile(filename)
            }
        }
    }

    func sendZPLFile(_ filepath: String) {
        print("Sending ZPL file: \(filepath)")

        let printers = loadPrinters()
        print("Loaded \(printers.count) printers")

        if printers.isEmpty {
            print("No printers configured")
            showAlert(message: "No printers configured. Please configure printers first.")
            showSettings()
            // Don't quit - let them configure printers
            return
        }

        guard let fileData = try? Data(contentsOf: URL(fileURLWithPath: filepath)) else {
            print("Failed to read file")
            showAlert(message: "Failed to read ZPL file")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                NSApp.terminate(nil)
            }
            return
        }

        let fileName = URL(fileURLWithPath: filepath).lastPathComponent
        var successCount = 0

        for printer in printers {
            print("Sending to \(printer.ip):\(printer.port)")

            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/bin/cat")
            task.arguments = [filepath]

            let pipe = Pipe()
            task.standardOutput = pipe

            let ncTask = Process()
            ncTask.executableURL = URL(fileURLWithPath: "/usr/bin/nc")
            // Add timeout: -w 3 means wait max 3 seconds for connection
            // -G 5 means overall timeout of 5 seconds
            ncTask.arguments = ["-w", "3", "-G", "5", printer.ip, String(printer.port)]
            ncTask.standardInput = pipe

            do {
                try task.run()
                try ncTask.run()

                // Wait for cat to finish
                task.waitUntilExit()

                // Wait for nc with a timeout using DispatchQueue
                let deadline = DispatchTime.now() + .seconds(6)
                var timedOut = false

                DispatchQueue.global().async {
                    ncTask.waitUntilExit()
                }

                // Give it up to 6 seconds total
                let startTime = Date()
                while ncTask.isRunning && Date().timeIntervalSince(startTime) < 6 {
                    Thread.sleep(forTimeInterval: 0.1)
                }

                if ncTask.isRunning {
                    print("Timeout sending to \(printer.ip):\(printer.port)")
                    ncTask.terminate()
                    timedOut = true
                }

                if !timedOut && ncTask.terminationStatus == 0 {
                    successCount += 1
                    print("Successfully sent to \(printer.ip):\(printer.port)")
                } else {
                    print("Failed to send to \(printer.ip):\(printer.port)")
                }
            } catch {
                print("Error sending to \(printer.ip):\(printer.port) - \(error)")
            }
        }

        if successCount > 0 {
            showAlert(message: "Sent \(fileName) to \(successCount) printer(s)")
        } else {
            showAlert(message: "Failed to send file to any printers")
        }

        // Quit after showing result
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            NSApp.terminate(nil)
        }
    }

    func showAlert(message: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "ZPL Printer"
            alert.informativeText = message
            alert.alertStyle = .informational
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
    }

    @objc func showSettings() {
        print("Showing settings")

        if window == nil {
            let settingsWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 500, height: 400),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            settingsWindow.title = "Configure Printers"
            settingsWindow.center()

            let contentView = NSView(frame: settingsWindow.contentView!.bounds)
            contentView.autoresizingMask = [.width, .height]

            // Title
            let titleLabel = NSTextField(labelWithString: "Printer Configuration")
            titleLabel.font = NSFont.boldSystemFont(ofSize: 16)
            titleLabel.frame = NSRect(x: 20, y: 350, width: 460, height: 30)
            contentView.addSubview(titleLabel)

            // Instructions
            let instructionsLabel = NSTextField(wrappingLabelWithString: "Add printer IP addresses and ports below. Printers are saved to ~/.zplprinters\nYou can also edit that file manually (one printer per line: IP:PORT)")
            instructionsLabel.frame = NSRect(x: 20, y: 280, width: 460, height: 60)
            contentView.addSubview(instructionsLabel)

            // IP field
            let ipLabel = NSTextField(labelWithString: "IP Address:")
            ipLabel.frame = NSRect(x: 20, y: 240, width: 100, height: 20)
            contentView.addSubview(ipLabel)

            let ipField = NSTextField(frame: NSRect(x: 120, y: 240, width: 200, height: 24))
            ipField.placeholderString = "192.168.1.100"
            contentView.addSubview(ipField)

            // Port field
            let portLabel = NSTextField(labelWithString: "Port:")
            portLabel.frame = NSRect(x: 340, y: 240, width: 50, height: 20)
            contentView.addSubview(portLabel)

            let portField = NSTextField(frame: NSRect(x: 390, y: 240, width: 80, height: 24))
            portField.stringValue = "9100"
            contentView.addSubview(portField)

            // Add button
            let addButton = NSButton(frame: NSRect(x: 380, y: 200, width: 100, height: 32))
            addButton.title = "Add Printer"
            addButton.bezelStyle = .rounded
            addButton.target = self
            addButton.action = #selector(addPrinter(_:))
            contentView.addSubview(addButton)

            // List of printers
            let scrollView = NSScrollView(frame: NSRect(x: 20, y: 40, width: 460, height: 150))
            scrollView.hasVerticalScroller = true
            scrollView.autoresizingMask = [.width, .height]

            let textView = NSTextView(frame: scrollView.contentView.bounds)
            textView.isEditable = false
            textView.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
            scrollView.documentView = textView
            contentView.addSubview(scrollView)

            // Refresh button
            let refreshButton = NSButton(frame: NSRect(x: 20, y: 200, width: 120, height: 32))
            refreshButton.title = "Refresh List"
            refreshButton.bezelStyle = .rounded
            refreshButton.target = self
            refreshButton.action = #selector(refreshPrinterList(_:))
            contentView.addSubview(refreshButton)

            settingsWindow.contentView = contentView
            window = settingsWindow

            // Store references to fields
            ipField.identifier = NSUserInterfaceItemIdentifier("ipField")
            portField.identifier = NSUserInterfaceItemIdentifier("portField")
            textView.identifier = NSUserInterfaceItemIdentifier("printerList")
        }

        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        refreshPrinterList(nil)
    }

    @objc func addPrinter(_ sender: Any?) {
        guard let contentView = window?.contentView,
              let ipField = contentView.viewWithTag(0)?.superview?.subviews.first(where: { $0.identifier?.rawValue == "ipField" }) as? NSTextField,
              let portField = contentView.viewWithTag(0)?.superview?.subviews.first(where: { $0.identifier?.rawValue == "portField" }) as? NSTextField else {
            return
        }

        let ip = ipField.stringValue.trimmingCharacters(in: .whitespaces)
        let portString = portField.stringValue.trimmingCharacters(in: .whitespaces)

        guard !ip.isEmpty, let port = Int(portString), port > 0, port < 65536 else {
            showAlert(message: "Please enter a valid IP address and port number")
            return
        }

        let configPath = getConfigPath()
        let newLine = "\(ip):\(port)\n"

        if FileManager.default.fileExists(atPath: configPath) {
            if let handle = FileHandle(forWritingAtPath: configPath) {
                handle.seekToEndOfFile()
                handle.write(newLine.data(using: .utf8)!)
                handle.closeFile()
            }
        } else {
            try? newLine.write(toFile: configPath, atomically: true, encoding: .utf8)
        }

        ipField.stringValue = ""
        portField.stringValue = "9100"
        refreshPrinterList(nil)
    }

    @objc func refreshPrinterList(_ sender: Any?) {
        guard let contentView = window?.contentView,
              let textView = findTextView(in: contentView) else {
            return
        }

        let printers = loadPrinters()
        if printers.isEmpty {
            textView.string = "No printers configured yet.\n\nAdd printers using the fields above."
        } else {
            textView.string = "Configured Printers:\n\n" + printers.map { "\($0.ip):\($0.port)" }.joined(separator: "\n")
        }
    }

    func findTextView(in view: NSView) -> NSTextView? {
        if let textView = view as? NSTextView {
            return textView
        }
        for subview in view.subviews {
            if let found = findTextView(in: subview) {
                return found
            }
        }
        return nil
    }

    func loadPrinters() -> [Printer] {
        let configPath = getConfigPath()
        guard let contents = try? String(contentsOf: URL(fileURLWithPath: configPath), encoding: .utf8) else {
            return []
        }

        return contents.split(separator: "\n")
            .compactMap { line -> Printer? in
                let parts = line.split(separator: ":")
                guard parts.count == 2,
                      let port = Int(parts[1]) else { return nil }
                return Printer(ip: String(parts[0]), port: port)
            }
    }

    func getConfigPath() -> String {
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        return homeDir.appendingPathComponent(".zplprinters").path
    }
}

struct Printer {
    var ip: String
    var port: Int
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
