import { atom, read, update } from 'claude-code'
import type { Register } from 'claude-code'

const RESET_COMMAND_NAME = 'apt-devices-reset'

/** First try + one retry: the Testing Budget allows no more. */
const MAX_ENVIRONMENT_FAILURES = 2
const NO_FAILURES = 0

// Boundary before a command word: start, whitespace, shell operator, or a path
// separator (so `/usr/bin/adb` and `./gradlew` match). After it: end of word.
const START = String.raw`(?:^|[\s;&|()\x60'"/])`
const END = String.raw`(?=$|[\s;&|()\x60'"])`

/** Commands that need a reachable device, simulator or emulator. */
export const DEVICE_COMMAND_PATTERNS: readonly RegExp[] = [
  new RegExp(`${START}adb${END}`),
  new RegExp(`${START}xcrun\\s+(?:simctl|devicectl|xctrace)${END}`),
  new RegExp(`${START}ios-deploy${END}`),
  new RegExp(`${START}idevice[\\w-]*${END}`),
  new RegExp(`${START}emulator${END}`),
  new RegExp(
    `${START}flutter\\s+(?:run|drive|devices|attach|emulators|test\\s+(?:\\S+\\s+)*integration_test)`,
  ),
  new RegExp(`${START}maestro${END}`),
  new RegExp(`${START}detox${END}`),
  new RegExp(`${START}gradlew?(?:\\.bat)?\\s[^;&|]*\\bconnected\\w*`),
  new RegExp(`${START}react-native\\s+run-(?:android|ios)${END}`),
  new RegExp(`${START}expo\\s+run:(?:android|ios)${END}`),
  new RegExp(
    `${START}xcodebuild\\s[^;&|]*-destination\\s+['"]?[^'"]*(?:Simulator|platform=iOS)`,
  ),
]

/** Output that means the device environment, not the code, failed. */
export const ENVIRONMENT_FAILURE_PATTERNS: readonly RegExp[] = [
  /no (?:connected |attached )?devices/i,
  /no booted devices?/i,
  /device (?:is )?offline/i,
  /unauthori[sz]ed/i,
  /not found/i,
  /no such device/i,
  /unable to (?:connect|boot|locate a destination)/i,
  /could not find/i,
  /connection refused/i,
  /timed out/i,
  /timeout/i,
  /waiting for (?:any )?device/i,
  /exit code 124\b/i,
  /fail \(124\)/,
]

const DENY_MESSAGE =
  'Testing Budget: devices are unavailable after 2 environment failures. ' +
  'Do not retry or debug the connection. Move the remaining device tests to ' +
  "the user's checklist in seguimiento.md (\"Te toca probar\") and continue."
const BLOCKED_TOAST = 'Dispositivos no disponibles: pruebas pasadas a tu checklist'
const BLOCKED_STATUS = `Pruebas en dispositivo bloqueadas · /${RESET_COMMAND_NAME} al conectar`
const RESET_DESCRIPTION =
  'Reinicia el contador de fallos de dispositivo (Testing Budget)'
const RESET_REPLY =
  'Contador de fallos de dispositivo reiniciado. Ya se pueden volver a lanzar pruebas en dispositivo.'

const environmentFailures = atom(
  { plugin: 'apt-test-guard', key: 'environmentFailures' } as const,
  NO_FAILURES,
)

export const isDeviceCommand = (command: string): boolean =>
  DEVICE_COMMAND_PATTERNS.some(pattern => pattern.test(command))

export const isEnvironmentFailure = (output: string): boolean =>
  ENVIRONMENT_FAILURE_PATTERNS.some(pattern => pattern.test(output))

const isBlocked = (failures: number): boolean =>
  failures >= MAX_ENVIRONMENT_FAILURES

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: RESET_COMMAND_NAME,
      description: RESET_DESCRIPTION,
      immediate: true,
    })
    // A reload keeps $.state but not the status line: restore it.
    if (isBlocked(await read($, environmentFailures))) {
      $.ui.status(BLOCKED_STATUS)
    }

    return next(e)
  })

  on('command.run', { command: RESET_COMMAND_NAME }, async $ => {
    await update($, environmentFailures, () => NO_FAILURES)
    $.ui.status(undefined)

    return { text: RESET_REPLY }
  })

  on('tool.call', { tool: 'Bash' }, async ($, e, next) => {
    if (!isDeviceCommand(e.command)) {
      return next(e)
    }

    if (isBlocked(await read($, environmentFailures))) {
      $.ui.status(BLOCKED_STATUS)

      return { deny: DENY_MESSAGE }
    }

    const ran = await next(e)
    if (ran.deny !== undefined) {
      return ran
    }

    if (ran.isError !== true) {
      await update($, environmentFailures, () => NO_FAILURES)
      $.ui.status(undefined)

      return ran
    }

    const resultText = typeof ran.result === 'string' ? ran.result : ''
    const output = `${ran.text ?? ''}\n${resultText}`
    if (!isEnvironmentFailure(output)) {
      return ran
    }

    const failures = await update($, environmentFailures, count => count + 1)
    if (isBlocked(failures)) {
      $.ui.status(BLOCKED_STATUS)
      $.ui.toast(BLOCKED_TOAST)
    }

    return ran
  }).catch(($, e, next) => next(e))
}
