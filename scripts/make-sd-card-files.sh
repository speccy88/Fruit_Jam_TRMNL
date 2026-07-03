#!/usr/bin/env sh
set -eu

if [ "$#" -lt 3 ] || [ "$#" -gt 5 ]; then
  echo "Usage: $0 <output-dir-or-mounted-sd> <trmnl-id> <trmnl-token> [ssid] [password]" >&2
  exit 1
fi

dest=$1
trmnl_id=$2
trmnl_token=$3
ssid=${4:-}
password=${5:-}

mkdir -p "$dest/trmnl"

cat > "$dest/trmnl/device.json" <<EOF
{
  "TrmnlId": "$trmnl_id",
  "TrmnlToken": "$trmnl_token",
  "TrmnlApiUrl": "https://usetrmnl.com/api",
  "ImageFormat": "png"
}
EOF

if [ -n "$ssid" ]; then
  cat > "$dest/trmnl/wifi.conf" <<EOF
ssid=$ssid
password=$password
key_mgmt=3
cipher=2
EOF
fi

echo "Wrote TRMNL files under $dest/trmnl"
