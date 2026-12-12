import Foundation
import Testing

struct RunnerTests {
  @Test func displayName() {
    #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String == "MediFlow")
  }
}
