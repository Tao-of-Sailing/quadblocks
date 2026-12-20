import Darwin
import Foundation

var memory: UInt64 = 0
var count = 0
for arg in CommandLine.arguments.dropFirst() {
    guard let pid = Int32(arg) else { continue }
    var r = rusage_info_v0()
    let ok = withUnsafeMutablePointer(to: &r) {
        $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V0, $0) }
    }
    if ok == 0 {
        memory += r.ri_phys_footprint
        count += 1
    }
}
print(count, memory)
