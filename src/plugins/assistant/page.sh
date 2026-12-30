#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Prints the text of a page on the web, or a line that starts with "!" and says why not.
# A page can't lead it to this computer or the local network.

url=$1
folder=$(mktemp -d) || exit
trap 'rm -rf "$folder"' EXIT
trap exit TERM
export HOME="$folder"
ulimit -f 20000

fail() {
	echo "!$1"
	exit
}

public() {
	awk '
		/:/ { if (!/^[23][0-9a-f][0-9a-f][0-9a-f]:/ || /^2002:/ || /^2001:0?:/) bad = 1; next }
		{ split($0, n, ".")
		  if (n[1] == 0 || n[1] == 10 || n[1] == 127 || n[1] >= 224 || (n[1] == 100 && n[2] >= 64 && n[2] < 128) ||
			(n[1] == 169 && n[2] == 254) || (n[1] == 172 && n[2] >= 16 && n[2] < 32) || (n[1] == 192 && n[2] == 168) ||
			(n[1] == 192 && n[2] == 0) || (n[1] == 198 && (n[2] == 18 || n[2] == 19))) bad = 1 }
		END { exit bad || NR == 0 }'
}

for hop in 1 2 3 4 5 6; do
	case $url in
	http://* | https://*) ;;
	*) fail "It leads to something that isn't a page." ;;
	esac
	host=${url#*://}
	host=${host%%[/?#]*}
	host=${host%:80}
	host=${host%:443}
	case $host in
	'' | *. | *[!A-Za-z0-9.-]*) fail "Its address isn't one of a public page." ;;
	esac
	addresses=$(getent ahosts "$host" | awk '{ print $1 }' | sort -u)
	[ -n "$addresses" ] || fail "$host can't be reached."
	echo "$addresses" | public || fail "It leads to this computer or the local network."

	# the addresses that were checked, so that it can't get others now
	pinned=$(echo "$addresses" | paste -sd, -)
	answer=$(curl -qsg -m 15 --compressed --proto =http,https --resolve "$host:80:$pinned" --resolve "$host:443:$pinned" \
		-A "Mozilla/5.0 (X11; Linux x86_64) hem" -o "$folder/page" -w '%{http_code}\n%{redirect_url}\n%{content_type}' "$url") ||
		fail "$host didn't answer, or the page is too large."
	code=$(echo "$answer" | sed -n 1p)
	next=$(echo "$answer" | sed -n 2p)
	type=$(echo "$answer" | sed -n 3p | tr A-Z a-z)
	[ -n "$next" ] || break
	url=$next
done

[ "$code" = 200 ] || fail "$host refused it ($code)."
case $type in
text/html* | application/xhtml*)
	charset=$(echo "$type" | sed -n 's/.*charset="\{0,1\}\([a-z0-9_-]*\).*/\1/p')
	timeout 10 w3m -dump -T text/html ${charset:+-I "$charset"} -O UTF-8 -cols 140 "$folder/page"
	;;
text/* | application/json*) cat "$folder/page" ;;
*) fail "It is a file, not a page." ;;
esac | head -c 400000
