import Foundation

@main
struct Check {
    static func main() {
        for source in ["AC Power","Battery Power"] {
            let rows = Policy.read(source)
            print(source,rows.count,rows.filter { $0.matches == true }.count)
            for r in rows where r.matches != true { print(r.id,r.value ?? "?",r.standard ?? "?") }
        }
        precondition(Policy(id:"test",value:nil,standard:"开").matches == nil)
        precondition(Policy(id:"test",value:"关",standard:"开").matches == false)
        precondition(Policy(id:"test",value:"关",standard:"关").matches == true)
        if CommandLine.arguments.contains("--live") {
            let a = Assertions()
            precondition(a.start())
            sleep(3)
            a.stop()
            sleep(2)
        }
    }
}
