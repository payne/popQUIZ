#!/usr/bin/env bash
# Stop hook: rebuild a readable Markdown log of this session's conversation
# (user prompts, Claude's text replies, and a one-line entry per tool call) into claude-logs/ in the project.
set -euo pipefail
input=$(cat)
transcript=$(jq -r '.transcript_path // empty' <<<"$input")
session=$(jq -r '.session_id // "unknown"' <<<"$input")
[ -n "$transcript" ] && [ -f "$transcript" ] || exit 0

project="${CLAUDE_PROJECT_DIR:-$(pwd)}"
dir="$project/claude-logs"
mkdir -p "$dir"
# first(...) stops jq itself; piping into `head -1` breaks with pipefail (SIGPIPE) on long transcripts.
first_ts=$(jq -rn 'first(inputs | select(.type=="user" and .timestamp) | .timestamp) // empty' "$transcript" || true)
day=$(date -d "${first_ts:-now}" +%F 2>/dev/null || date +%F)
out="$dir/${day}_${session:0:8}.md"

{
  echo "# Claude Code session ${session}"
  echo
  jq -rs --arg project "$project/" '
    # One line of text, at most n characters, safe inside a Markdown code span.
    def short($n): (split("\n")[0] | gsub("`"; "'"'"'")) as $l | if ($l | length) > $n then $l[0:$n] + "…" else $l end;
    def rel: if type == "string" then ltrimstr($project) else . end;
    def summary:
      .name as $name | .input as $in |
      if $name == "Bash" then
        ([($in.description // empty)] + ["`" + ($in.command | ltrimstr("cd " + ($project | rtrimstr("/")) + " && ") | short(140)) + "`"]
          + (if $in.run_in_background then ["(background)"] else [] end)) | join(" — ")
      elif ($in.file_path? // null) != null then "`" + ($in.file_path | rel) + "`"
      elif $name == "Agent" then ($in.description // "")
      elif $name == "Skill" then "`" + ($in.skill // "") + "`"
      elif $name == "ToolSearch" then "`" + ($in.query // "" | short(100)) + "`"
      else
        ([$in | to_entries[] | select(.value | type == "string") | "\(.key): \(.value | rel | short(80))"][0:2] | join(", "))
        | if . == "" then "" else "`" + . + "`" end
      end;

    # Which tool calls failed, from the tool results that follow them.
    ([.[] | select(.type == "user") | .message.content | select(type == "array") | .[]
      | select(.type == "tool_result" and .is_error == true) | {key: .tool_use_id, value: true}] | from_entries) as $failed |

    .[] |
    select((.type == "user" or .type == "assistant") and (.isMeta != true)) |
    ((.timestamp // "") | if . == "" then "" else (sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601 | localtime | strftime("%Y-%m-%d %H:%M:%S")) end) as $ts |
    if .type == "user" then
      (.message.content |
        if type == "string" then .
        else ([.[]? | select(.type == "text") | .text] | join("\n")) end) as $t |
      select(($t | length) > 0 and ($t | startswith("<") | not)) |
      "\n---\n\n## 🧑 You — \($ts)\n\n\($t)\n"
    else
      .message.content[]? |
      if .type == "text" and (.text | length) > 0 then
        "\n---\n\n## 🤖 Claude — \($ts)\n\n\(.text)\n"
      elif .type == "tool_use" then
        "- 🔧 **\(.name)** \(summary)\(if $failed[.id] then " — ❌ failed" else "" end)"
      else empty end
    end
  ' "$transcript"
} > "$out.tmp" && mv "$out.tmp" "$out"
