import Testing
@testable import MacColi

@Suite struct ColimaYAMLTests {
    @Test(arguments: [
        (#"hostname: """#, nil),
        ("hostname: ''", nil),
        ("hostname:", nil),
        (#"hostname: "dev""#, "dev"),
        ("hostname: 'dev'", "dev"),
        ("hostname: dev", "dev"),
        ("hostname: dev # comment", "dev"),
        (#"hostname: "dev" # comment"#, "dev"),
        (#"hostname: "a#b""#, "a#b"),
    ] as [(String, String?)])
    func scalarValue(line: String, expected: String?) {
        #expect(ColimaService.scalarValue(of: Substring(line), key: "hostname") == expected)
    }
}
