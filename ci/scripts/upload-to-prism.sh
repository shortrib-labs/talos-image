#!/bin/sh
# Uploads a raw disk image to Prism Central as a DISK_IMAGE, through the v3
# API: create the image, PUT the file to it, wait for it to be COMPLETE.
# Skips the upload when an image of that name already exists.
#
#   upload-to-prism.sh <file> <image-name> <description>
#
# Environment: PRISM_ENDPOINT (host:port), PRISM_USERNAME, PRISM_PASSWORD,
# PRISM_CLUSTER (the Prism Element cluster to store it on, by name).
# Prism's certificate is self-signed (*.nutanix.local), so TLS isn't
# verified, the same as CAPX's insecure: true.
set -eu

file=$1
name=$2
description=$3

api="https://${PRISM_ENDPOINT}/api/nutanix/v3"
auth="$(mktemp)"
trap 'rm -f "$auth"' EXIT
printf 'user = "%s:%s"\n' "$PRISM_USERNAME" "$PRISM_PASSWORD" > "$auth"

prism() {
  # prism <method> <path> [json-body]
  if [ $# -ge 3 ]; then
    curl -sSfk -K "$auth" -X "$1" -H 'Content-Type: application/json' "${api}$2" -d "$3"
  else
    curl -sSfk -K "$auth" -X "$1" -H 'Content-Type: application/json' "${api}$2"
  fi
}

existing=$(prism POST /images/list "$(jq -nc --arg n "$name" '{kind: "image", length: 500, filter: ("name==" + $n)}')" |
  jq -r --arg n "$name" '[.entities[] | select(.spec.name == $n)] | length')
if [ "$existing" -gt 0 ]; then
  echo "image ${name} already exists in Prism; not uploading"
  exit 0
fi

cluster_uuid=$(prism POST /clusters/list '{"kind": "cluster", "length": 100}' |
  jq -r --arg c "$PRISM_CLUSTER" '.entities[] | select(.spec.name == $c) | .metadata.uuid')
if [ -z "$cluster_uuid" ]; then
  echo "no Prism Element cluster named ${PRISM_CLUSTER}" >&2
  exit 1
fi

image_uuid=$(prism POST /images "$(jq -nc --arg n "$name" --arg d "$description" \
  '{metadata: {kind: "image"}, spec: {name: $n, description: $d, resources: {image_type: "DISK_IMAGE"}}}')" |
  jq -r .metadata.uuid)
echo "created image ${name} (${image_uuid}); uploading $(du -h "$file" | cut -f1)"

wait_for() {
  # wait_for <image-uuid> <state>: poll until the image reaches state, or fail
  i=0
  while [ $i -lt 180 ]; do
    state=$(prism GET "/images/$1" | jq -r .status.state)
    [ "$state" = "$2" ] && return 0
    [ "$state" = "ERROR" ] && { echo "image $1 is in ERROR" >&2; return 1; }
    i=$((i + 1))
    sleep 10
  done
  echo "image $1 never reached $2 (last: ${state})" >&2
  return 1
}

# The create is asynchronous; the image must exist before it takes a file.
wait_for "$image_uuid" COMPLETE

curl -sSfk -K "$auth" -X PUT \
  -H 'Content-Type: application/octet-stream' \
  -H "X-Nutanix-Destination-Cluster: ${cluster_uuid}" \
  -T "$file" "${api}/images/${image_uuid}/file"

wait_for "$image_uuid" COMPLETE
size=$(prism GET "/images/${image_uuid}" | jq -r .status.resources.size_bytes)
expected=$(stat -c %s "$file")
if [ "$size" != "$expected" ]; then
  echo "Prism holds ${size} bytes for ${name}, but ${file} is ${expected}" >&2
  exit 1
fi
echo "uploaded ${name}: ${size} bytes"
