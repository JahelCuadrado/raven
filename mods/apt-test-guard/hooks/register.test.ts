import { expect, test } from 'claude-code/testing'
import type { TestBody } from 'claude-code/testing'

type Engine = Parameters<TestBody>[0]
type On = Parameters<TestBody>[1]

const DEVICE_COMMAND = 'adb -s emulator-5554 shell am instrument -w com.app.test'
const NO_DEVICES_ERROR = 'Exit code 1\nadb: no devices/emulators found'
const TERMINAL_COLUMNS = 80
const DENY_PREFIX = /^Testing Budget: devices are unavailable/

type EngineCalls = { count: number }

// The test's own tool.call hook stands for the engine: it runs the command
// unless the plugin denied it first, so `calls.count` says what really ran.
const engineThatFails = (
  on: On,
  calls: EngineCalls,
  shouldFail: () => boolean,
): void => {
  on('tool.call', () => {
    calls.count += 1

    return shouldFail()
      ? { isError: true, result: NO_DEVICES_ERROR, text: NO_DEVICES_ERROR }
      : { result: { stdout: 'OK', stderr: '', interrupted: false } }
  })
}

const startSession = async (
  $: Engine,
  on: On,
): Promise<void> => {
  on('command.register', () => ({ value: { command: 'apt-devices-reset' } }))
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
}

test('two environment failures deny the third device command', async ($, on) => {
  const calls: EngineCalls = { count: 0 }
  engineThatFails(on, calls, () => true)
  await startSession($, on)

  const first = await $.tool.call({ tool: 'Bash', command: DEVICE_COMMAND })
  const second = await $.tool.call({ tool: 'Bash', command: DEVICE_COMMAND })
  const third = await $.tool.call({ tool: 'Bash', command: DEVICE_COMMAND })

  expect(first.isError).toBe(true)
  expect(second.isError).toBe(true)
  expect(third.deny ?? third.text).toMatch(DENY_PREFIX)
  expect(calls.count).toBe(2)
})

test('a successful device command resets the count', async ($, on) => {
  const calls: EngineCalls = { count: 0 }
  let isFailing = true
  engineThatFails(on, calls, () => isFailing)
  await startSession($, on)

  await $.tool.call({ tool: 'Bash', command: DEVICE_COMMAND })
  isFailing = false
  await $.tool.call({ tool: 'Bash', command: 'xcrun simctl list devices' })
  isFailing = true
  await $.tool.call({ tool: 'Bash', command: DEVICE_COMMAND })
  const afterReset = await $.tool.call({ tool: 'Bash', command: DEVICE_COMMAND })

  expect(afterReset.deny).toBeUndefined()
  expect(calls.count).toBe(4)
})

test('a non-device command is never denied', async ($, on) => {
  const calls: EngineCalls = { count: 0 }
  engineThatFails(on, calls, () => true)
  await startSession($, on)

  await $.tool.call({ tool: 'Bash', command: DEVICE_COMMAND })
  await $.tool.call({ tool: 'Bash', command: DEVICE_COMMAND })
  const plain = await $.tool.call({ tool: 'Bash', command: 'npm test' })

  expect(plain.deny).toBeUndefined()
  expect(plain.text ?? '').not.toMatch(DENY_PREFIX)
  expect(calls.count).toBe(3)
})

test('a code failure on a device is not counted as an environment failure', async ($, on) => {
  const calls: EngineCalls = { count: 0 }
  on('tool.call', () => {
    calls.count += 1
    const assertion = 'Exit code 1\nExpected: true, Actual: false'

    return { isError: true, result: assertion, text: assertion }
  })
  await startSession($, on)

  for (let attempt = 0; attempt < 3; attempt += 1) {
    await $.tool.call({ tool: 'Bash', command: 'flutter test integration_test' })
  }

  expect(calls.count).toBe(3)
})

test('/apt-devices-reset unblocks device commands', async ($, on) => {
  const calls: EngineCalls = { count: 0 }
  engineThatFails(on, calls, () => true)
  await startSession($, on)

  await $.tool.call({ tool: 'Bash', command: DEVICE_COMMAND })
  await $.tool.call({ tool: 'Bash', command: DEVICE_COMMAND })
  const blocked = await $.tool.call({ tool: 'Bash', command: DEVICE_COMMAND })
  expect(blocked.deny ?? blocked.text).toMatch(DENY_PREFIX)

  const reply = await $.command.run({
    command: 'apt-devices-reset',
    args: '',
    origin: { kind: 'composer' },
    presentation: { isFullscreen: false, columns: TERMINAL_COLUMNS },
  })
  expect(reply.text).toMatch(/reiniciado/)

  const afterReset = await $.tool.call({ tool: 'Bash', command: DEVICE_COMMAND })
  expect(afterReset.deny).toBeUndefined()
  expect(calls.count).toBe(3)
})
