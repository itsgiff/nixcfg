# skillpush: get your phone skills (local.nix, phoneSkills) into the Claude,
# ChatGPT and Gemini apps. Those apps have no upload API, so you upload the
# zip by hand and this records it in modules/ai/local/uploads.tsv, which
# stops the reminder on the next switch.
#
#   skillpush                           what each app still needs
#   skillpush <skill>...                copy the zips to ~/Downloads/skill-uploads/
#                                       and show where to upload them
#   skillpush --done <skill> [app...]   record the built version as uploaded
#                                       (claude, chatgpt, gemini; all three by default)

bundle="$HOME/.local/share/skill-uploads"
uploads="$HOME/.nixcfg/modules/ai/local/uploads.tsv"
outdir="$HOME/Downloads/skill-uploads"
all_apps=(claude chatgpt gemini)

if [ ! -f "$bundle/manifest.tsv" ]; then
  echo "No phone skills are built on this machine yet: run nixSwitch first." >&2
  exit 1
fi

built_version() {
  awk -F'\t' -v s="$1" '$1 == s { print $2 }' "$bundle/manifest.tsv"
}

uploaded_version() {
  if [ -f "$uploads" ]; then
    awk -F'\t' -v s="$1" -v a="$2" '$1 == s && $2 == a { v = $3 } END { print v }' "$uploads"
  fi
}

skills() {
  cut -f1 "$bundle/manifest.tsv"
}

need_skill() {
  if [ -z "$(built_version "$1")" ]; then
    echo "$1 isn't a phone skill. Phone skills: $(skills | tr '\n' ' ')" >&2
    exit 1
  fi
}

status() {
  local skill version app got synced
  while IFS= read -r skill; do
    version=$(built_version "$skill")
    echo "$skill (version $version)"
    for app in "${all_apps[@]}"; do
      got=$(uploaded_version "$skill" "$app")
      if [ "$got" = "$version" ]; then
        printf '  %-8s up to date\n' "$app"
      elif [ -z "$got" ]; then
        printf '  %-8s never recorded: skillpush %s\n' "$app" "$skill"
      else
        printf '  %-8s has %s: skillpush %s\n' "$app" "$got" "$skill"
      fi
    done
    # Claude Code (Mac) keeps a copy of each account skill, so Claude's
    # side can be checked for real, not just from uploads.tsv.
    for synced in "$HOME"/.claude/skills/synced/*/"$skill"; do
      [ -d "$synced" ] || continue
      if diff -rq -x .DS_Store "$bundle/$skill" "$synced" >/dev/null 2>&1; then
        echo "  (your claude.ai copy matches this version)"
      else
        echo "  (your claude.ai copy differs from this version)"
      fi
    done
  done < <(skills)
}

push() {
  local skill
  mkdir -p "$outdir"
  for skill in "$@"; do
    need_skill "$skill"
    cp -f "$bundle/$skill.zip" "$outdir/$skill.zip"
    chmod u+w "$outdir/$skill.zip"
    echo "$outdir/$skill.zip (version $(built_version "$skill"))"
  done
  cat <<'EOF'

Upload each zip to:
  Claude   claude.ai > Customize > Skills > + > Upload a skill
  ChatGPT  chatgpt.com > Plugins > Skills > + > Upload from computer
  Gemini   gemini.google.com > Customize > Skills > Upload
If an app says the skill already exists, delete the old one there first.
Then run: skillpush --done <skill> [claude|chatgpt|gemini]
EOF
  if [ "$(uname)" = Darwin ]; then open "$outdir"; else xdg-open "$outdir" >/dev/null 2>&1 || true; fi
}

done_() {
  local skill="$1" version app tmp
  shift
  need_skill "$skill"
  if [ ! -f "$uploads" ]; then
    echo "$uploads not found: is ~/.nixcfg pulled?" >&2
    exit 1
  fi
  version=$(built_version "$skill")
  local apps=("$@")
  [ ${#apps[@]} -gt 0 ] || apps=("${all_apps[@]}")
  for app in "${apps[@]}"; do
    case " ${all_apps[*]} " in
      *" $app "*) ;;
      *) echo "Unknown app $app (use: ${all_apps[*]})" >&2; exit 1 ;;
    esac
  done
  for app in "${apps[@]}"; do
    tmp=$(mktemp)
    awk -F'\t' -v s="$skill" -v a="$app" '!($1 == s && $2 == a)' "$uploads" > "$tmp"
    printf '%s\t%s\t%s\t%s\n' "$skill" "$app" "$version" "$(date +%Y-%m-%d)" >> "$tmp"
    cat "$tmp" > "$uploads"
    rm -f "$tmp"
    echo "Recorded $skill $version as uploaded to $app"
  done
  echo
  echo "Commit it: cd ~/.nixcfg && git add modules/ai/local/uploads.tsv && gcm \"chore(ai): record $skill uploads\" && git push"
}

case "${1:-}" in
  "") status ;;
  -h|--help)
    echo "skillpush                           what each app still needs"
    echo "skillpush <skill>...                copy the zips to ~/Downloads/skill-uploads/"
    echo "skillpush --done <skill> [app...]   record an upload (claude, chatgpt, gemini; default all)"
    ;;
  --done)
    shift
    if [ $# -eq 0 ]; then echo "Usage: skillpush --done <skill> [app...]" >&2; exit 1; fi
    done_ "$@"
    ;;
  *) push "$@" ;;
esac
