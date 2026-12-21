#!/usr/bin/env bash
# Run on Linux with openssl, passing a private PEM file (never its contents on the command line).
set -euo pipefail
version=$1 dir=$2 key=$3
[[ $version =~ ^(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})$ ]]
test -n "${WindowsUpdatePublicKey:?Set the trusted base64 DER SPKI public key}"
actual=$(openssl pkey -in "$key" -pubout -outform DER | openssl base64 -A)
[[ $actual == "$WindowsUpdatePublicKey" ]]
size_info=$(openssl pkey -in "$key" -pubout | openssl pkey -pubin -text -noout)
[[ $size_info =~ \((3072|4096)\ bit ]]
cd "$dir"
setup="JustTypeIt-Setup-$version.exe"
size=$(wc -c < "$setup" | tr -d '[:space:]')
(( size > 0 && size <= 268435456 ))
hash=$(openssl dgst -sha256 -r "$setup" | awk '{print $1}')
printf 'JustTypeIt-win-x64-setup\n%s\n%s\n%s\n' "$version" "$size" "$hash" > windows-update.txt
openssl dgst -sha256 -sign "$key" -sigopt rsa_padding_mode:pkcs1 -out windows-update.txt.sig windows-update.txt
