import Foundation

/// Signature for strategy providers registered in `PermissionRegistry`.
public typealias GuidancePlanBuilder = @Sendable (PermissionKind, GuidanceContext) -> GuidancePlan

/// Signature for host-supplied permission status probes (e.g., for extensions or custom permissions).
public typealias PermissionStatusProbe = @Sendable (PermissionKind) async -> PermissionAuthorizationStatus

/// Thread-safe, extensible registry mapping `(PermissionKind, OSProfile)` to a `GuidancePlan`.
/// Future macOS pane renames or flow changes can be adapted by calling `register(overrideFor:builder:)`
/// without modifying library internals.
public final class PermissionRegistry: @unchecked Sendable {
    public static let shared = PermissionRegistry()

    private let lock = NSLock()
    private var overrides: [String: GuidancePlanBuilder] = [:]
    private var statusProbes: [String: PermissionStatusProbe] = [:]

    public init() {}

    public func register(overrideFor registryKey: String, builder: @escaping GuidancePlanBuilder) {
        lock.lock()
        let previous = overrides.updateValue(builder, forKey: registryKey)
        lock.unlock()
        // Release replaced closure outside the lock in case its deinit re-enters this registry.
        withExtendedLifetime(previous) {}
    }

    public func register(overrideFor kind: PermissionKind, builder: @escaping GuidancePlanBuilder) {
        register(overrideFor: kind.registryKey, builder: builder)
    }

    public func removeOverride(for registryKey: String) {
        lock.lock()
        let previous = overrides.removeValue(forKey: registryKey)
        lock.unlock()
        withExtendedLifetime(previous) {}
    }

    public func removeOverride(for kind: PermissionKind) {
        removeOverride(for: kind.registryKey)
    }

    public func register(statusProbeFor registryKey: String, probe: @escaping PermissionStatusProbe) {
        lock.lock()
        let previous = statusProbes.updateValue(probe, forKey: registryKey)
        lock.unlock()
        withExtendedLifetime(previous) {}
    }

    public func register(statusProbeFor kind: PermissionKind, probe: @escaping PermissionStatusProbe) {
        register(statusProbeFor: kind.id, probe: probe)
    }

    public func removeStatusProbe(for registryKey: String) {
        lock.lock()
        let previous = statusProbes.removeValue(forKey: registryKey)
        lock.unlock()
        withExtendedLifetime(previous) {}
    }

    public func removeStatusProbe(for kind: PermissionKind) {
        removeStatusProbe(for: kind.id)
    }

    public func statusProbe(for kind: PermissionKind) -> PermissionStatusProbe? {
        lock.lock()
        let probe = statusProbes[kind.id] ?? statusProbes[kind.registryKey]
        lock.unlock()
        return probe
    }

    public func plan(for permission: PermissionKind, context: GuidanceContext) -> GuidancePlan {
        lock.lock()
        let customBuilder = overrides[permission.registryKey]
        let hasStatusProbe = (statusProbes[permission.id] ?? statusProbes[permission.registryKey]) != nil
        lock.unlock()

        if let customBuilder {
            return customBuilder(permission, context)
        }
        return Self.builtInPlan(for: permission, context: context, hasStatusProbe: hasStatusProbe)
    }
}
