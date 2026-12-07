# Shared by the setup scripts: kit location and settings (config.env overrides the defaults).
kit=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
. "$kit/config.env.example"
[ -f "$kit/config.env" ] && . "$kit/config.env"
arch=$(dpkg --print-architecture)
