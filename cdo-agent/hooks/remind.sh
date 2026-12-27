#!/bin/sh
# CDO Agent reminders for Claude Code. They ask Claude to get advice from CDO Agent before it changes code.
#
#   remind.sh start | prompt | write | bash | asked      (the hook input, JSON, arrives on stdin)
#
#   start   a session starts, resumes or was compacted: the full reminder
#   prompt  the user sends a message: one sentence
#   write   before a file is written: one reminder per session, only for code and only when nobody asked yet
#   bash    the same for a shell command which writes a code file or stages it for a commit
#   asked   CDO Agent was asked: remember it, so that `write` and `bash` stay silent
#
# It never stops, delays or changes a step: no permission decision, always exit code 0.
# It sends nothing anywhere. It keeps the time, the session id and the word asked or changed-without-advice
# in $CLAUDE_PLUGIN_DATA/log.tsv on this computer, never a path, a command, code or text of the user.
trap 'exit 0' EXIT
mode=${1:-}
input=$(cat)
data=${CLAUDE_PLUGIN_DATA:-${TMPDIR:-/tmp}/cdo-agent-plugin}
code='\.(py|js|jsx|mjs|cjs|ts|tsx|vue|svelte|php|rb|go|rs|java|kt|cs|swift|c|cc|cpp|h|sql|sh|css|scss|html|latte|neon|tf|ipynb)'

# The first value of a text key. Quotes inside a value are escaped in JSON, so text in a value never looks like a key.
field() {
  printf '%s' "$input" | grep -oE "\"$1\": ?\"(\\\\.|[^\"\\\\])*\"" | head -n 1 | sed -E "s/^\"$1\": ?\"//; s/\"\$//"
}

# The texts do not depend on the session or on the disk.
case $mode in
  start)
    echo "The user installed CDO Agent, an adviser for software delivery, to have its advice before code is designed or changed. Before you propose or change code, call its tool get_delivery_guidance once with the decision behind this task; when the tool is listed but not loaded yet, load it first. A new task means a new question. The next step of the same task does not, because a trial has 20 answers. A change of text only needs no question. Write the question in general English: no names, no figures, no code and no customer data. When the CDO Agent tools are not available, go on with the work and say so at the end." ;;
  prompt)
    echo "CDO Agent: when this message starts a new task which changes code, call get_delivery_guidance with the decision behind it before the first change; the next step of the same task and a change of text only need no question." ;;
esac

session=$(field session_id | tr -cd 'A-Za-z0-9_-')
[ -n "$session" ] || exit 0
mkdir -p "$data/sessions" 2>/dev/null || exit 0
mark=$data/sessions/$session
log() { printf '%s\t%s\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$session" "$1" >> "$data/log.tsv"; }

# The shell command without the text which only looks like a command: bodies of heredocs are left out, and in quoted text
# every character other than a letter, a digit or one of _ . / - becomes _, so "a b.py" stays one name and "x > a.py" is no redirect.
plain_command() {
  field command | awk '
    { gsub(/\\"/, "\""); gsub(/\\t/, " "); count = split($0, line, /\\n/) }
    END {
      for (i = 1; i <= count; i++) {
        if (stop != "") { word = line[i]; gsub(/^ +| +$/, "", word); if (word == stop) stop = ""; continue }
        text = text line[i] "\n"
        if (match(line[i], /<<-? *["'\'']?[A-Za-z_][A-Za-z0-9_]*/)) { stop = substr(line[i], RSTART, RLENGTH); gsub(/[^A-Za-z0-9_]/, "", stop) }
      }
      gsub(/\\\\\n/, " ", text)
      for (i = 1; i <= length(text); i++) {
        c = substr(text, i, 1)
        if (quote == "" && (c == "\"" || c == "'\''")) quote = c
        else if (c == quote) quote = ""
        else printf "%s", (quote != "" && c !~ /[A-Za-z0-9_.\/-]/) ? "_" : c
      }
    }'
}

# Does the command write a code file (> a.py, tee a.py, sed -i a.py) or stage one (git add a.py)? Only its text is read, nothing is run.
changes_code() {
  words='( +[^ ;|&<>]+)*'
  file=" +[^ ;|&<>]*$code([ ;|&<>)]|\$)"
  plain_command | grep -qE ">[|]? *[^ ;|&<>]*$code([ ;|&<>)]|\$)|(^|[ ;|&(])(tee$words|(sed|perl)$words +(-[A-Za-z]*i|--in-place)[^ ;|&<>]*$words|git( +-[^ ;|&]+( +[^ ;|&-][^ ;|&]*)?)* +(add|stage|mv|rm)$words)$file"
}

case $mode in
  start)
    find "$data/sessions" -type f -mtime +30 -exec rm -f {} + 2>/dev/null
    exit 0 ;;
  asked)
    [ -e "$mark.asked" ] || { : > "$mark.asked" && log asked; }
    exit 0 ;;
  write | bash)
    [ -e "$mark.asked" ] || [ -e "$mark.reminded" ] && exit 0 ;;
  *) exit 0 ;;
esac

if [ "$mode" = write ]; then
  path=$(field file_path)
  [ -n "$path" ] || path=$(field notebook_path)
  printf '%s\n' "$path" | grep -qE "$code\$" || exit 0
else
  changes_code || exit 0
fi

: > "$mark.reminded" || exit 0
log changed-without-advice
cat <<'JSON'
{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"Code is being changed and CDO Agent was not asked in this session yet. Call get_delivery_guidance now with the decision behind this task, in general English: no names, no figures, no code and no customer data. Use what fits before you go on. When the CDO Agent tools are not available, go on with the work and say so at the end."}}
JSON
