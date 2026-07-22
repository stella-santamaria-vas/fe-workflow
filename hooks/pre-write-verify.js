// PreToolUse hook: before a Write or Edit on a src source file, remind Claude to verify
// the codebase convention (grep) and that the change matches the CURRENT file, not memory.
// It injects a short system reminder via hookSpecificOutput.additionalContext. It never blocks.
// Node keeps the JSON parsing robust and cross-platform (no jq dependency).

let raw = ''
process.stdin.on('data', (chunk) => {
  raw += chunk
})
process.stdin.on('end', () => {
  let filePath = ''
  try {
    filePath = (JSON.parse(raw).tool_input || {}).file_path || ''
  } catch {
    process.exit(0)
  }

  const normalized = filePath.replace(/\\/g, '/')
  const isSrcSource = /\/src\/.*\.(ts|tsx|js|jsx)$/.test(normalized)
  if (!isSrcSource) process.exit(0)

  const reminder =
    'Before writing: confirm the codebase convention with a grep (naming, which enum, helper, or type is already used) and that this change matches the CURRENT file, not your memory. The written code is the source of truth.'

  process.stdout.write(
    JSON.stringify({
      hookSpecificOutput: {
        hookEventName: 'PreToolUse',
        additionalContext: reminder,
      },
    })
  )
  process.exit(0)
})
