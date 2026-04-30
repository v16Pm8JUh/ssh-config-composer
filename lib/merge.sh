# shellcheck shell=bash

die() {
  printf 'ssh-config-build: %s\n' "$*" >&2
  exit 2
}

fragment_files() {
  local dir=$1
  local file
  for file in "$dir"/*.conf; do
    [[ -e $file ]] || continue
    printf '%s\n' "$file"
  done
}

trim_include_target() {
  local value=$1
  value=${value%%#*}
  value=${value%"${value##*[![:space:]]}"}
  printf '%s' "$value"
}

expand_fragment() {
  local file=$1
  local depth=$2
  local line target match
  local -a matches=()

  if (( depth > 16 )); then
    die "include depth exceeded at $file"
  fi
  if [[ -n ${EXPAND_STACK[$file]:-} ]]; then
    die "include cycle detected at $file"
  fi
  EXPAND_STACK[$file]=1

  while IFS= read -r line || [[ -n $line ]]; do
    if [[ $line =~ ^[[:space:]]*Include[[:space:]]+(.+)$ ]]; then
      target=$(trim_include_target "${BASH_REMATCH[1]}")
      [[ -n $target ]] || die "empty Include in $file"
      if [[ $target != /* ]]; then
        target=$(dirname "$file")/$target
      fi
      matches=()
      while IFS= read -r match; do
        if [[ -n $match ]]; then
          matches+=("$match")
        fi
      done < <(compgen -G "$target" || true)
      if (( ${#matches[@]} == 0 )); then
        die "Include target not found: $target"
      fi
      for match in "${matches[@]}"; do
        expand_fragment "$match" $((depth + 1))
      done
    else
      printf '%s\n' "$line"
    fi
  done < "$file"

  unset 'EXPAND_STACK[$file]'
}

render_config() {
  local dir=$1
  local file
  declare -gA EXPAND_STACK=()
  while IFS= read -r file; do
    expand_fragment "$file" 0
  done < <(fragment_files "$dir")
}

assert_unique_hosts() {
  local file=$1
  awk '
    /^[[:space:]]*Host[[:space:]]+/ {
      line = $0
      sub(/^[[:space:]]*Host[[:space:]]+/, "", line)
      sub(/[[:space:]]*#.*/, "", line)
      count = split(line, patterns, /[[:space:]]+/)
      for (i = 1; i <= count; i++) {
        if (patterns[i] in seen) {
          printf "duplicate Host pattern: %s\n", patterns[i] > "/dev/stderr"
          bad = 1
        }
        seen[patterns[i]] = 1
      }
    }
    END { exit bad ? 1 : 0 }
  ' "$file"
}
