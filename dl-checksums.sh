#!/usr/bin/env sh
set -e
MIRROR=https://github.com/linkedin
APP=Burrow
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

# platforms that must be present in every release
REQUIRED="linux_amd64"

dl() {
    ver=$1
    lchecksums=$2
    os=$3
    arch=$4
    archive_type=${5:-tar.gz}
    platform="${os}_${arch}"
    file="${APP}_${ver}_${platform}.${archive_type}"
    # https://github.com/linkedin/Burrow/releases/download/v1.3.6/Burrow_1.3.6_darwin_amd64.tar.gz
    url=$MIRROR/$APP/releases/download/v$ver/$file
    sum=$(awk -v f="$file" '$2 == f || $2 == "*" f {print $1}' "$lchecksums")
    if [ -z "$sum" ]; then
        case " $REQUIRED " in
            *" $platform "*)
                echo "ERROR: $file missing from checksums for $ver" >&2
                exit 1
                ;;
        esac
        # upstream does not publish this platform for this version
        echo "NOTE: $ver has no $file; skipping" >&2
        return 0
    fi
    if ! printf '%s' "$sum" | grep -Eq '^[0-9a-f]{64}$'; then
        echo "ERROR: bad sha256 for $file: '$sum'" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver() {
    ver=$1
    checksums="${APP}_${ver}_checksums.txt"
    # https://github.com/linkedin/Burrow/releases/download/v1.3.6/Burrow_1.3.6_checksums.txt
    url=$MIRROR/$APP/releases/download/v$ver/$checksums
    lchecksums="${DIR}/${checksums}"
    if ! curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" "$url"; then
        echo "ERROR: failed to download $url" >&2
        exit 1
    fi

    printf "  # %s\n" "$url"
    printf "  '%s':\n" "$ver"

    dl "$ver" "$lchecksums" darwin amd64
    dl "$ver" "$lchecksums" darwin arm64
    dl "$ver" "$lchecksums" linux amd64
    dl "$ver" "$lchecksums" linux arm64
    dl "$ver" "$lchecksums" windows amd64
    dl "$ver" "$lchecksums" windows arm64
}

for v in "${@:-1.9.6}"; do
    dl_ver "$v"
done
