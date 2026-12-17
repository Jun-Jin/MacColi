import SwiftUI

/// Sidebar row showing how full the VM disk is. Clicking it opens
/// `DiskUsagePopover` with the per-category breakdown and a path to Clean Up.
struct DiskUsageRow: View {
    @Environment(AppState.self) private var state
    /// Set to open the parent's prune confirmation from the popover's Clean Up
    /// button, so the sidebar and the popover share one confirmation dialog.
    @Binding var confirmPrune: Bool
    @State private var showPopover = false

    var body: some View {
        if let disk = state.vmDisk {
            Button { showPopover = true } label: {
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("Disk")
                        Spacer()
                        Text("\(Format.bytes(disk.usedBytes)) / \(Format.bytes(disk.totalBytes))")
                            .monospacedDigit()
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    ProgressView(value: min(disk.fraction, 1))
                        .tint(DiskUsageLevel(disk.fraction).color)
                        .controlSize(.small)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("VM disk \(Int((disk.fraction * 100).rounded()))% used — click for details")
            .popover(isPresented: $showPopover, arrowEdge: .trailing) {
                DiskUsagePopover(snapshot: disk) {
                    showPopover = false
                    confirmPrune = true
                }
            }
        }
    }
}

/// Colors the fill bar: normal, then a warning at 80 % and critical at 90 %,
/// where large pulls or builds start to risk "no space left on device".
private enum DiskUsageLevel {
    case normal, warning, critical

    init(_ fraction: Double) {
        switch fraction {
        case 0.9...: self = .critical
        case 0.8...: self = .warning
        default: self = .normal
        }
    }

    var color: Color {
        switch self {
        case .normal: return .accentColor
        case .warning: return .orange
        case .critical: return .red
        }
    }
}

/// Breakdown of VM disk usage: the in-VM total, what docker attributes it to
/// (with reclaimable space), and what the disk images occupy on the Mac.
private struct DiskUsagePopover: View {
    @Environment(AppState.self) private var state
    let snapshot: VMDiskUsage
    let onCleanUp: () -> Void

    var body: some View {
        // Prefer the live reading over the snapshot captured when opened, so
        // the forced re-measure on appear shows up immediately.
        let disk = state.vmDisk ?? snapshot
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text("VM Disk").font(.headline)
                    Spacer()
                    Text("\(Int((disk.fraction * 100).rounded()))%")
                        .font(.headline)
                        .monospacedDigit()
                        .foregroundStyle(DiskUsageLevel(disk.fraction).color)
                }
                ProgressView(value: min(disk.fraction, 1))
                    .tint(DiskUsageLevel(disk.fraction).color)
                Text("\(Format.bytes(disk.usedBytes)) used · \(Format.bytes(disk.availableBytes)) free of \(Format.bytes(disk.totalBytes))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            breakdown

            if let host = state.hostDiskBytes {
                Divider()
                row("On this Mac", size: host, note: nil)
                    .help("Space the VM's disk images take on the Mac. Space freed inside the VM is not always returned, so this can exceed the VM's usage.")
            }

            Divider()
            Button(action: onCleanUp) {
                Label("Clean Up…", systemImage: "sparkles").frame(maxWidth: .infinity)
            }
            .disabled(state.isBusy)
            .help("docker system prune — remove unused containers, images, networks, and build cache older than 24h")
        }
        .padding(16)
        .frame(width: 300)
        .task { await state.loadDockerDiskUsage() }
    }

    @ViewBuilder
    private var breakdown: some View {
        if let entries = state.dockerDiskUsage, !entries.isEmpty {
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                ForEach(entries) { entry in
                    row(entry.label, size: entry.sizeBytes,
                        note: entry.reclaimableBytes > 0
                            ? "\(Format.bytes(entry.reclaimableBytes)) reclaimable" : nil)
                }
            }
        } else if state.isLoadingDockerDiskUsage {
            Divider()
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text("Measuring…").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func row(_ title: String, size: Int64, note: String?) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
            Spacer()
            VStack(alignment: .trailing, spacing: 1) {
                // Format.bytes renders 0 as "—"; a category that's genuinely
                // empty reads better as a size.
                Text(size > 0 ? Format.bytes(size) : "0 MB").monospacedDigit()
                if let note {
                    Text(note)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
        }
        .font(.callout)
    }
}
