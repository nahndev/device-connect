#!/usr/bin/env node
// PreToolUse(Bash) hook: blocks `git commit` whose message is not a Conventional Commit.
// Exit 2 + stderr blocks the commit and feeds the reason back to Claude.
import { readFileSync } from 'node:fs';

const COMMIT_TYPES = ['feat', 'fix', 'chore', 'docs', 'style', 'refactor', 'perf', 'test', 'build', 'ci', 'revert'];

function readPayload() {
  try {
    return JSON.parse(readFileSync(0, 'utf8'));
  } catch {
    return {};
  }
}

function commitMessage(fullCommand) {
  const command = fullCommand.slice(fullCommand.search(/\bgit\s+commit\b/));
  const heredoc = command.match(/\$\(\s*cat\s+<<-?\s*['"]?(\w+)['"]?\n([\s\S]*?)\n\s*\1\b/);
  if (heredoc) return heredoc[2].split('\n').find((l) => l.trim())?.trim();
  const inline = command.match(/(?:^|\s)(?:-[a-zA-Z]*m|--message)[\s=]*(?:"((?:[^"\\]|\\.)*)"|'([^']*)')/);
  const text = inline?.[1] ?? inline?.[2];
  return text?.split('\n').find((l) => l.trim())?.trim();
}

const command = readPayload().tool_input?.command ?? '';
if (!/\bgit\s+commit\b/.test(command)) process.exit(0);

const message = commitMessage(command);
if (!message || /^(Merge|Revert) /.test(message)) process.exit(0);

const re = new RegExp(`^(${COMMIT_TYPES.join('|')})(\\([a-z0-9-]+\\))?!?: \\S`);
if (!re.test(message)) {
  process.stderr.write(`Commit message "${message}" must follow Conventional Commits (type(scope): subject)\n`);
  process.exit(2);
}
