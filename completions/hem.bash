# SPDX-License-Identifier: GPL-3.0-or-later
# hem itself knows what can come next.

_hem()
{
	local cur=${COMP_WORDS[COMP_CWORD]} name
	COMPREPLY=()
	while IFS=$'\t' read -r name _; do
		case $cur in
		[\"\']*) [[ $name == "${cur:1}"* ]] && COMPREPLY+=("$name") ;;
		*) [[ $name == "${cur//\\/}"* ]] && COMPREPLY+=("$(printf %q "$name")") ;;
		esac
	done < <(hem complete "${COMP_WORDS[@]:1:COMP_CWORD-1}" 2>/dev/null)
}
complete -F _hem hem
