#if canImport(Testing)
import Testing
import ImProCheckSupport

@Test func cApiWrapperSmokeChecks() throws {
    try runImProChecks()
}
#else
import ImProCheckSupport

let _improTestsRequireRuntimeCheck: Void = ()
#endif
