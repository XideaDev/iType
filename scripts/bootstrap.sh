#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "${ROOT_DIR}"

echo "==> 1/4 Checking Vendor/librime (librime 1.17.0)..."
LIBRIME_DIR="${ROOT_DIR}/Vendor/librime"
RIME_HEADER="${LIBRIME_DIR}/dist/include/rime_api.h"
RIME_DYLIB="${LIBRIME_DIR}/dist/lib/librime.1.17.0.dylib"
RIME_PLUGINS_DIR="${LIBRIME_DIR}/dist/lib/rime-plugins"

if [ ! -f "${RIME_HEADER}" ] || [ ! -f "${RIME_DYLIB}" ] \
   || [ ! -f "${RIME_PLUGINS_DIR}/librime-lua.dylib" ] \
   || [ ! -f "${RIME_PLUGINS_DIR}/librime-octagram.dylib" ] \
   || [ ! -f "${RIME_PLUGINS_DIR}/librime-predict.dylib" ]; then
  TMP_RIME="$(mktemp -d /tmp/itype-librime.XXXXXX)"
  trap 'rm -rf "${TMP_RIME}"' EXIT
  RIME_URL="https://github.com/rime/librime/releases/download/1.17.0/rime-33e7814-macOS-universal.tar.bz2"
  echo "Downloading ${RIME_URL}..."
  curl -fL --retry 2 --connect-timeout 15 --max-time 180 "${RIME_URL}" -o "${TMP_RIME}/librime.tar.bz2"
  rm -rf "${LIBRIME_DIR}"
  mkdir -p "${LIBRIME_DIR}"
  tar -xjf "${TMP_RIME}/librime.tar.bz2" -C "${LIBRIME_DIR}"
  rm -rf "${TMP_RIME}"
  trap - EXIT
else
  echo "Vendor/librime already present, skipping download."
fi

for req_file in \
  "${RIME_HEADER}" \
  "${RIME_DYLIB}" \
  "${RIME_PLUGINS_DIR}/librime-lua.dylib" \
  "${RIME_PLUGINS_DIR}/librime-octagram.dylib" \
  "${RIME_PLUGINS_DIR}/librime-predict.dylib"; do
  if [ ! -f "${req_file}" ]; then
    echo "ERROR: Missing expected librime artifact: ${req_file}" >&2
    exit 1
  fi
done

echo "==> Inspecting dynamic library dependencies..."
otool -L "${RIME_DYLIB}" "${RIME_PLUGINS_DIR}"/*.dylib

echo "==> 2/4 Checking Resources/SharedSupport (rime-ice)..."
if [ ! -f "${ROOT_DIR}/Resources/SharedSupport/rime_ice.schema.yaml" ]; then
  "${ROOT_DIR}/scripts/setup_rime_ice.sh"
else
  echo "Resources/SharedSupport already present, skipping."
fi
if [ ! -f "${ROOT_DIR}/Resources/SharedSupport/rime_ice.schema.yaml" ]; then
  echo "ERROR: Missing Resources/SharedSupport/rime_ice.schema.yaml" >&2
  exit 1
fi

echo "==> 3/4 Checking Resources/Dictionaries/oh_my_rime..."
OH_MY_RIME_DIR="${ROOT_DIR}/Resources/Dictionaries/oh_my_rime"
if [ ! -f "${OH_MY_RIME_DIR}/rime_mint.schema.yaml" ]; then
  mkdir -p "${ROOT_DIR}/Resources/Dictionaries"
  rm -rf "${OH_MY_RIME_DIR}"
  git clone --depth 1 https://github.com/Mintimate/oh-my-rime.git "${OH_MY_RIME_DIR}"
else
  echo "Resources/Dictionaries/oh_my_rime already present, skipping."
fi
if [ ! -f "${OH_MY_RIME_DIR}/rime_mint.schema.yaml" ]; then
  echo "ERROR: Missing ${OH_MY_RIME_DIR}/rime_mint.schema.yaml" >&2
  exit 1
fi

echo "==> 4/4 Checking Resources/Dictionaries/wanxiang..."
WANXIANG_DIR="${ROOT_DIR}/Resources/Dictionaries/wanxiang"
if [ ! -f "${WANXIANG_DIR}/wanxiang.schema.yaml" ]; then
  TMP_WX="$(mktemp -d /tmp/itype-wanxiang.XXXXXX)"
  trap 'rm -rf "${TMP_WX}"' EXIT
  WX_URL="$(python3 -c '
import json, urllib.request
req = urllib.request.Request(
    "https://api.github.com/repos/amzxyz/rime_wanxiang/releases/latest",
    headers={"User-Agent": "iType-Bootstrap"}
)
data = json.loads(urllib.request.urlopen(req, timeout=20).read())
for asset in data.get("assets", []):
    name = asset.get("name", "")
    if name == "rime-wanxiang-base.zip" or (name.endswith(".zip") and "base" in name and "pro" not in name):
        print(asset["browser_download_url"])
        break
')"
  if [ -z "${WX_URL}" ]; then
    echo "ERROR: Could not resolve rime-wanxiang-base.zip release URL" >&2
    exit 1
  fi
  echo "Downloading ${WX_URL}..."
  curl -fL --retry 2 --connect-timeout 15 --max-time 180 "${WX_URL}" -o "${TMP_WX}/wanxiang.zip"
  mkdir -p "${TMP_WX}/extracted"
  ditto -xk "${TMP_WX}/wanxiang.zip" "${TMP_WX}/extracted"
  SCHEMA_FILE="$(find "${TMP_WX}/extracted" -name "wanxiang.schema.yaml" -print -quit)"
  if [ -z "${SCHEMA_FILE}" ]; then
    echo "ERROR: wanxiang.schema.yaml not found inside archive" >&2
    exit 1
  fi
  SCHEMA_DIR="$(dirname "${SCHEMA_FILE}")"
  mkdir -p "${ROOT_DIR}/Resources/Dictionaries"
  rm -rf "${WANXIANG_DIR}"
  mv "${SCHEMA_DIR}" "${WANXIANG_DIR}"
  rm -rf "${TMP_WX}"
  trap - EXIT
else
  echo "Resources/Dictionaries/wanxiang already present, skipping."
fi
if [ ! -f "${WANXIANG_DIR}/wanxiang.schema.yaml" ]; then
  echo "ERROR: Missing ${WANXIANG_DIR}/wanxiang.schema.yaml" >&2
  exit 1
fi

echo "==> Bootstrap complete! All dependencies and dictionaries are ready."
