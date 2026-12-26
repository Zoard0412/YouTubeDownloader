import Foundation

@main
enum Main {
    static func main() {
        let args = Array(CommandLine.arguments.dropFirst())
        if CLI.handles(args) {
            CLI.run(args)
        } else if let first = args.first, first.hasPrefix("--") {
            // Elírt diagnosztikai kapcsoló ne az appot nyissa meg a valódi letöltési sorral.
            print("ismeretlen kapcsoló: \(first) (lásd --help)")
            exit(2)
        } else {
            DownloaderApp.main()
        }
    }
}
