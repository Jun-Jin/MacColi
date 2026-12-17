import Testing
@testable import MacColi

@Suite struct DiskUsageTests {
    @Test func parsesFirstFilesystemRow() throws {
        let out = """
        Filesystem     1024-blocks     Used Available Capacity Mounted on
        /dev/vdb1        102626232 40000000  57379688      42% /mnt/lima-colima
        /dev/vda1         20134592  3000000  17117808      15% /
        """
        let usage = try #require(VMDiskUsage.parse(dfOutput: out))
        #expect(usage.totalBytes == 102_626_232 * 1024)
        #expect(usage.usedBytes == 40_000_000 * 1024)
        #expect(usage.availableBytes == 57_379_688 * 1024)
        #expect(abs(usage.fraction - 40_000_000.0 / 97_379_688.0) < 1e-9)
    }

    @Test func fallsBackToRootWhenDataDirIsMissing() throws {
        // df prints the error to stderr, so stdout holds only the `/` row.
        let out = """
        Filesystem 1024-blocks Used Available Capacity Mounted on
        /dev/vda1     20134592 3000000 17117808     15% /
        """
        let usage = try #require(VMDiskUsage.parse(dfOutput: out))
        #expect(usage.totalBytes == 20_134_592 * 1024)
    }

    @Test func rejectsUnparseableOutput() {
        #expect(VMDiskUsage.parse(dfOutput: "") == nil)
        #expect(VMDiskUsage.parse(dfOutput: "ssh: connect to host failed") == nil)
    }

    @Test func decodesDockerSystemDfRow() {
        let raw = DockerDiskUsageEntry.Raw(type: "Local Volumes", totalCount: "4",
                                           size: "1.5GB", reclaimable: "500MB (33%)")
        let entry = DockerDiskUsageEntry(raw)
        #expect(entry.label == "Volumes")
        #expect(entry.totalCount == 4)
        #expect(entry.sizeBytes == 1_500_000_000)
        #expect(entry.reclaimableBytes == 500_000_000)
    }
}
