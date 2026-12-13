# skillpush: get your phone skills (local.nix, phoneSkills) into the Claude,
# ChatGPT and Gemini apps. Those apps have no upload API, so you upload the
# zip by hand and this records it in modules/ai/local/uploads.tsv, which
# stops the reminder on the next switch.
#
# A phone bundle (phoneBundles in local.nix, such as hindepoint) counts as one
# skill here: one zip, one row per app.
#
#   skillpush                           what each app still needs
#   skillpush --all                     copy every zip that an app still needs to
#                                       ~/Downloads/skill-uploads/ (emptied first)
#   skillpush <skill>...                copy just these zips there
#   skillpush --done-all [app...]       record every pending upload at once
#   skillpush --done <skill> [app...]   record one skill's upload
#                                       (apps: claude, chatgpt, gemini; all three by default)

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

# Apps that don't have the built version of a skill yet, one per line.
stale_apps() {
  local version app
  version=$(built_version "$1")
  for app in "${all_apps[@]}"; do
    [ "$(uploaded_version "$1" "$app")" = "$version" ] || echo "$app"
  done
}

need_apps() {
  local app
  for app in "$@"; do
    case " ${all_apps[*]} " in
      *" $app "*) ;;
      *) echo "Unknown app $app (use: ${all_apps[*]})" >&2; exit 1 ;;
    esac
  done
}

need_uploads() {
  if [ ! -f "$uploads" ]; then
    echo "$uploads not found: is ~/.nixcfg pulled?" >&2
    exit 1
  fi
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
        printf '  %-8s never recorded\n' "$app"
      else
        printf '  %-8s has %s\n' "$app" "$got"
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
  if [ -n "$(pending)" ]; then
    echo
    echo "To catch up: skillpush --all, upload the zips, then skillpush --done-all"
  fi
}

# Skills that some app doesn't have the built version of, one per line.
pending() {
  local skill
  while IFS= read -r skill; do
    [ -z "$(stale_apps "$skill")" ] || echo "$skill"
  done < <(skills)
}

copy_zip() {
  cp -f "$bundle/$1.zip" "$outdir/$1.zip"
  chmod u+w "$outdir/$1.zip"
}

upload_help() {
  cat <<EOF

Upload each zip to the apps listed for it:
  claude   claude.ai > Customize > Skills > + > Upload a skill
  chatgpt  chatgpt.com > Plugins > Skills > + > Upload from computer
  gemini   gemini.google.com > Customize > Skills > Upload
If an app says the skill already exists, delete the old one there first.
Then run: $1
EOF
  if [ "$(uname)" = Darwin ]; then open "$outdir"; else xdg-open "$outdir" >/dev/null 2>&1 || true; fi
}

push() {
  local skill
  mkdir -p "$outdir"
  for skill in "$@"; do
    need_skill "$skill"
    copy_zip "$skill"
    echo "$outdir/$skill.zip (version $(built_version "$skill"))"
  done
  upload_help "skillpush --done <skill> [claude|chatgpt|gemini]"
}

push_all() {
  local skill list
  list=$(pending)
  if [ -z "$list" ]; then
    echo "Every phone skill is up to date in every app."
    return
  fi
  mkdir -p "$outdir"
  rm -f "$outdir"/*.zip
  while IFS= read -r skill; do
    copy_zip "$skill"
    printf '%s.zip (version %s) -> %s\n' "$skill" "$(built_version "$skill")" "$(stale_apps "$skill" | paste -sd' ' -)"
  done <<< "$list"
  echo "(in $outdir)"
  upload_help "skillpush --done-all   (or: skillpush --done-all <app>..., for the apps you did)"
}

# Record one skill as uploaded to one app.
record() {
  local skill="$1" app="$2" version tmp
  version=$(built_version "$skill")
  tmp=$(mktemp)
  awk -F'\t' -v s="$skill" -v a="$app" '!($1 == s && $2 == a)' "$uploads" > "$tmp"
  printf '%s\t%s\t%s\t%s\n' "$skill" "$app" "$version" "$(date +%Y-%m-%d)" >> "$tmp"
  cat "$tmp" > "$uploads"
  rm -f "$tmp"
  echo "Recorded $skill $version as uploaded to $app"
}

commit_hint() {
  echo
  echo "Commit it: cd ~/.nixcfg && git add modules/ai/local/uploads.tsv && gcm \"chore(ai): record $1 uploads\" && git push"
}

done_all() {
  local skill app n=0
  need_uploads
  local apps=("$@")
  [ ${#apps[@]} -gt 0 ] || apps=("${all_apps[@]}")
  need_apps "${apps[@]}"
  while IFS= read -r skill; do
    for app in "${apps[@]}"; do
      if [ "$(uploaded_version "$skill" "$app")" != "$(built_version "$skill")" ]; then
        record "$skill" "$app"
        n=$((n + 1))
      fi
    done
  done < <(skills)
  if [ "$n" -eq 0 ]; then
    echo "Nothing to record: ${apps[*]} already have every phone skill."
  else
    commit_hint "phone skill"
  fi
}


done_() {
  local skill="$1" app
  shift
  need_skill "$skill"
  need_uploads
  local apps=("$@")
  [ ${#apps[@]} -gt 0 ] || apps=("${all_apps[@]}")
  need_apps "${apps[@]}"
  for app in "${apps[@]}"; do
    record "$skill" "$app"
  done
  commit_hint "$skill"
}

case "${1:-}" in
  "") status ;;
  -h|--help)
    echo "skillpush                           what each app still needs"
    echo "skillpush --all                     copy every zip an app still needs to ~/Downloads/skill-uploads/"
    echo "skillpush <skill>...                copy just these zips there"
    echo "skillpush --done-all [app...]       record every pending upload (claude, chatgpt, gemini; default all)"
    echo "skillpush --done <skill> [app...]   record one skill's upload"
    ;;
  --all) push_all ;;
  --done-all)
    shift
    done_all "$@"
    ;;
  --done)
    shift
    if [ $# -eq 0 ]; then echo "Usage: skillpush --done <skill> [app...]" >&2; exit 1; fi
    done_ "$@"
    ;;
  *) push "$@" ;;
esac
