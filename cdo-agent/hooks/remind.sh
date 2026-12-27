#!/bin/sh
# CDO Agent reminders for Claude Code. They ask Claude to get advice from CDO Agent before it changes code.
#
#   remind.sh start | prompt | change | asked      (the hook input, one line of JSON, arrives on stdin)
#
#   start   a session starts, resumes or was compacted: the full reminder
#   prompt  the user sends a message: one sentence
#   change  before a file is written or a shell command runs: one reminder per session, only when it writes code
#           and only when nobody asked yet
#   asked   CDO Agent was asked: note it, so that "change" stays silent in this session
#
# It never stops, delays or changes a step: no permission decision, always exit code 0.
# It sends nothing anywhere. It keeps the time, the session id and the word asked or changed-without-advice
# in the file log.tsv on this computer, never a path, a command, code or text of the user.

case $1 in
  start)
    echo "The user installed CDO Agent, an adviser for software delivery, to have its advice before code is designed or changed. Before you propose or change code, call its tool get_delivery_guidance once with the decision behind this task; when the tool is listed but not loaded yet, load it first. A new task means a new question. The next step of the same task does not, because a trial has 20 answers. A change of text only needs no question. Write the question in general English: no names, no figures, no code and no customer data. When the CDO Agent tools are not available, go on with the work and say so at the end."
    exit 0 ;;
  prompt)
    echo "CDO Agent: when this message starts a new task which changes code, call get_delivery_guidance with the decision behind it before the first change; the next step of the same task and a change of text only need no question."
    exit 0 ;;
esac

# The value of session_id. Quotes inside other values are escaped in JSON, so their text never looks like this key.
read -r input
session=${input#*\"session_id\":\"}
session=${session%%\"*}
case $session in
  "" | *[!A-Za-z0-9_-]*) exit 0 ;;
esac

[ -n "${CLAUDE_PLUGIN_DATA}" ] || exit 0
mkdir -p "${CLAUDE_PLUGIN_DATA}" 2>/dev/null || exit 0

if [ "$1" = asked ]; then
  grep -qs "$session.asked" "${CLAUDE_PLUGIN_DATA}/log.tsv" || date -u "+%Y-%m-%dT%H:%M:%SZ%t$session%tasked" >> "${CLAUDE_PLUGIN_DATA}/log.tsv"
  exit 0
fi

# Asked or reminded in this session already.
grep -qs "$session" "${CLAUDE_PLUGIN_DATA}/log.tsv" && exit 0

# A file tool with a code file, or a shell command which writes a code file (> a.py, tee a.py, sed -i a.py) or stages one
# (git add a.py). Of a command only the first line up to the first quote is read, for sed and perl also the quoted
# expression. Nothing of it is run. The single quote is read as ~, so that the pattern can stand in single quotes.
printf '%s' "$input" | tr "'" '~' | grep -qE '"((file_path|notebook_path)":"[^"]*|command":"[^~"\\]*([^~"\\=-]>[|]? *(\\"|~)?[^ ;|&<>~"\\]*|[ ;|&(]tee [^~"\\;|&]*~?[^~"\\;|&]*|(sed|perl) ([^~"\\;&]* )?-[A-Za-z]*i(~[^~"]*~|[^~"\\;&|])*~?[^~"\\;&| ]*|git (-C [^ ~"\\]+ )?(add|mv|rm) ([^~"\\;|&]*~)?[^~"\\;|&]*))\.(py|js|jsx|mjs|cjs|ts|tsx|vue|svelte|php|rb|go|rs|java|kt|cs|swift|c|cc|cpp|h|sql|sh|css|scss|html|latte|neon|tf|ipynb)([ ;|&)~"\\<]|$)' || exit 0

date -u "+%Y-%m-%dT%H:%M:%SZ%t$session%tchanged-without-advice" >> "${CLAUDE_PLUGIN_DATA}/log.tsv" || exit 0
echo '{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"Code is being changed and CDO Agent was not asked in this session yet. Call get_delivery_guidance now with the decision behind this task, in general English: no names, no figures, no code and no customer data. Use what fits before you go on. When the CDO Agent tools are not available, go on with the work and say so at the end."}}'
exit 0
