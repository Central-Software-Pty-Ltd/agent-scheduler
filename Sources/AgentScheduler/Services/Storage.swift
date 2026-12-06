import Foundation

struct Storage {
    static let standard = Storage(root: URL.applicationSupportDirectory.appending(path: "AgentScheduler", directoryHint: .isDirectory))

    let root: URL
    var tasks: URL { root.appending(path: "tasks", directoryHint: .isDirectory) }
    var runs: URL { root.appending(path: "runs", directoryHint: .isDirectory) }
    var runner: URL { root.appending(path: "run.sh") }
    var log: URL { root.appending(path: "launchd.log") }

    func prepare() {
        for dir in [tasks, runs] {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        try? Self.runnerScript.write(to: runner, atomically: true, encoding: .utf8)
        try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: runner.path)
    }

    func loadTasks() -> [ClaudeTask] {
        ((try? FileManager.default.contentsOfDirectory(at: tasks, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "json" }
            .compactMap { try? JSONDecoder().decode(ClaudeTask.self, from: Data(contentsOf: $0)) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func write(_ task: ClaudeTask) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try? encoder.encode(task).write(to: tasks.appending(path: "\(task.id).json"), options: .atomic)
    }

    func trash(_ id: String) {
        for url in [tasks.appending(path: "\(id).json"), runs.appending(path: id)] {
            try? FileManager.default.trashItem(at: url, resultingItemURL: nil)
        }
    }

    func requestRun(_ id: String) {
        let dir = runs.appending(path: id, directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: dir.appending(path: "now").path, contents: nil)
    }

    func errorLog(_ id: String, _ run: TaskRun) -> URL {
        runs.appending(path: "\(id)/\(run.stamp).err")
    }

    func lastRun(_ id: String, reusing previous: TaskRun?) -> TaskRun? {
        let dir = runs.appending(path: id, directoryHint: .isDirectory)
        let names = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
        guard let stamp = names.filter({ $0.hasSuffix(".json") }).map({ String($0.dropLast(5)) }).max() else { return nil }
        if let previous, previous.stamp == stamp, previous.exitCode != nil { return previous }
        let exitText = try? String(contentsOf: dir.appending(path: "\(stamp).exit"), encoding: .utf8)
        let exitCode = exitText.flatMap { Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        let output = exitCode == nil ? nil : (try? JSONSerialization.jsonObject(with: Data(contentsOf: dir.appending(path: "\(stamp).json")))) as? [String: Any]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd'T'HH-mm-ss"
        return TaskRun(
            stamp: stamp,
            started: formatter.date(from: stamp) ?? .distantPast,
            exitCode: exitCode,
            sessionID: output?["session_id"] as? String,
            result: output?["result"] as? String
        )
    }

    private static let runnerScript = """
    #!/bin/zsh -l
    source ~/.zshrc >/dev/null 2>&1
    root=${0:A:h}
    task=$root/tasks/$1.json
    field() { plutil -extract $1 raw -o - $task 2>/dev/null }
    instructions=$(field instructions)
    [[ -z ${instructions//[[:space:]]/} ]] && exit 0
    runs=$root/runs/$1
    mkdir -p $runs
    folder=$(field folder)
    check=$(field check)
    if [[ $(field repeats) == every && -n ${check//[[:space:]]/} && ! -e $runs/now ]]; then
      print -r -- "Check this with your tools: $check

    Reply with one word: RUN if it is true now, otherwise SKIP." |
        (cd "$folder" && claude -p --model claude-haiku-5-5 --permission-mode auto --output-format json) > $runs/check.out 2> $runs/check.err
      reply=$(plutil -extract result raw -o - $runs/check.out 2>/dev/null)
      answer=${(U)reply//[^[:alpha:]]/}
      case $answer in
        (SKIP*) rm -f $runs/check.failed; exit 0 ;;
        (RUN*) rm -f $runs/check.failed ;;
        (*) [[ -e $runs/check.failed ]] && exit 1; : > $runs/check.failed ;;
      esac
    fi
    rm -f $runs/now
    out=$runs/$(date +%Y-%m-%dT%H-%M-%S)
    : > $out.json
    if [[ -e $runs/check.failed ]]; then
      { cat $runs/check.err; print -r -- "The check answered neither RUN nor SKIP: $reply" } > $out.err
      print 1 > $out.exit
      exit 1
    fi
    cd "$folder" 2> $out.err || { print 1 > $out.exit; exit 1 }
    print -r -- $instructions | caffeinate -i claude -p --model claude-opus-5-5 --permission-mode auto --output-format json > $out.json 2>> $out.err
    code=$?
    print $code > $out.exit
    exit $code

    """
}
