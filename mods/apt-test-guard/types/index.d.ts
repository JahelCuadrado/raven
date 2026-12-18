/** Environment failures of device commands counted in this session. */
export type AptTestGuardFailureCount = number

declare module 'claude-code' {
  interface PluginState {
    'apt-test-guard': { environmentFailures: AptTestGuardFailureCount }
  }
}
