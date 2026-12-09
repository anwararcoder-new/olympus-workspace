#!/usr/bin/env bash
#
# Test runner.
#
#   ./test.sh --output_path <file> base   run the suite as it stands before the change
#   ./test.sh --output_path <file> new    run the cases the change adds
#
# Writes a per-case JUnit XML report to --output_path. Nothing is installed here: the image
# already carries the toolchain, every dependency and a warm target directory.

set -uo pipefail

MODE=""
OUTPUT_PATH=""

while [ "$#" -gt 0 ]; do
    case "$1" in
        -o | --output_path | --output-path)
            OUTPUT_PATH="${2:-}"
            shift 2
            ;;
        --output_path=* | --output-path=*)
            OUTPUT_PATH="${1#*=}"
            shift
            ;;
        base | new)
            MODE="$1"
            shift
            ;;
        *)
            shift
            ;;
    esac
done

if [ -z "$MODE" ]; then
    echo "usage: $0 [--output_path <file>] {base|new}" >&2
    exit 2
fi

if [ -z "$OUTPUT_PATH" ]; then
    OUTPUT_PATH="junit-${MODE}.xml"
fi
case "$OUTPUT_PATH" in
    /*) ;;
    *) OUTPUT_PATH="$(pwd)/$OUTPUT_PATH" ;;
esac
mkdir -p "$(dirname "$OUTPUT_PATH")"

cd "$(dirname "$0")" || exit 1

# Every dependency is baked into the image, so nothing here needs the network. Saying so
# keeps cargo from stalling on lookups that cannot succeed in an offline run.
export CARGO_NET_OFFLINE=true
export CARGO_HOME="${CARGO_HOME:-/opt/cargo}"
export RUSTUP_HOME="${RUSTUP_HOME:-/opt/rustup}"
export PATH="$CARGO_HOME/bin:$PATH"

NEW_TEST="flexfec-7c41d9"

# The cargo targets to run, and the sources whose cases those targets must report.
TARGETS=()
SOURCES=()
if [ "$MODE" = "new" ]; then
    TARGETS=(--test "$NEW_TEST")
    SOURCES=("tests/$NEW_TEST.rs")
else
    # The suite as it stands before the change: the unit tests of the library and the
    # integration tests the repository already has. The list is fixed, so a test file a
    # solution adds is never built here.
    BASE_TESTS=(
        abs-capture-time amr-wb api-errors app-specific-feedback audio-inactive-probe
        bidirectional change-ssrc-reset-receive color-space comfort-noise common
        config-validation contiguous crypto-compliance data-channel-direct data-channel dlrr
        drv_input dtls-close dtls-error-readiness dtls-fingerprint dtls-retransmit dtls-security
        early-rtx-padding flappy-ice-state g722 handshake-direct ice-candidates
        ice-lite-connectivity ice-remote-binding-keepalive ice-restart idle-rtc
        keyframe-requests keyframes loss malformed-packet-injection mediatime-backwards
        mtu-compliance nack network-conditions no-local-media-added no-pre-ice-feedback
        partial-init pii pli-feedback poll-scaling red remb remove-media-while-pacer-queued
        repeated rtcp-request-timeout rtp-direct-csrc rtp-direct-mid-rid rtp-direct-mid
        rtp-direct-reset-ssrc rtp-direct-ssrc rtp-direct-with-roc rtp-sequence rtp_to_frame
        rtx-cache-0 sdp-m-recycle sdp-negotiation sdp-rtx-apt sdp-unique-mids
        simulcast-rid-mapping srtp-replay-attack ssrc-zero-probe ssrc_zero_feedback
        stale-network-time-after-pause stats stream-lifecycle tele twcc
        unidirectional-r-create-media unidirectional user-rtp-header-extension vla writer-borrow
        bwe
    )
    TARGETS=(--lib)
    for stem in "${BASE_TESTS[@]}"; do
        if [ -f "tests/$stem.rs" ] || [ -f "tests/$stem/main.rs" ]; then
            TARGETS+=(--test "$stem")
        fi
    done
fi

WORK="$(mktemp -d)"
LOG="$WORK/cargo.log"

cargo test -p str0m "${TARGETS[@]}" --no-fail-fast >"$LOG" 2>&1
STATUS=$?
cat "$LOG"

# Turn the run into a per-case report. Each target's cases follow a line such as
# `Running tests/nack.rs (...)`, and each case reads `test some::name ... ok`.
python3 - "$LOG" "$OUTPUT_PATH" "$MODE" "$STATUS" "${SOURCES[@]}" <<'PY'
import os, re, sys, xml.etree.ElementTree as ET

log_path, out_path, mode, status = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
sources = sys.argv[5:]
text = open(log_path, encoding="utf-8", errors="replace").read()

suites = ET.Element("testsuites", name="str0m")
element = ET.SubElement(suites, "testsuite", name="str0m::" + mode)
total = failures = skipped = unreported = 0


def target_name(path):
    if path == "src/lib.rs":
        return "lib"
    if path.endswith("/main.rs"):
        return os.path.basename(os.path.dirname(path))
    return os.path.splitext(os.path.basename(path))[0]


def add(name, classname, kind=None, message="", detail=""):
    global total, failures, skipped
    case = ET.SubElement(element, "testcase", name=name, classname=classname)
    total += 1
    if kind == "failure":
        failures += 1
        ET.SubElement(case, "failure", message=message).text = detail
    elif kind == "skipped":
        skipped += 1
        ET.SubElement(case, "skipped")


reported = {}
saw_failure = False
parts = re.split(r"^\s+Running (?:unittests )?(\S+)[^\n]*$", text, flags=re.M)
for i in range(1, len(parts) - 1, 2):
    target = target_name(parts[i])
    body = parts[i + 1]
    names = reported.setdefault(target, set())
    for name, outcome in re.findall(r"^test (\S+) \.\.\. (ok|FAILED|ignored)", body, re.M):
        names.add(name.rsplit("::", 1)[-1])
        if outcome == "FAILED":
            saw_failure = True
            found = re.search(
                r"^---- %s stdout ----\n(.*?)(?=^---- |^failures:|\Z)" % re.escape(name),
                body,
                re.S | re.M,
            )
            detail = found.group(1).strip() if found else "case failed"
            add(target + "::" + name, target, "failure", "case failed", detail)
        elif outcome == "ignored":
            add(target + "::" + name, target, "skipped")
        else:
            add(target + "::" + name, target)

# A case the selection names but the log never mentions did not get to run, because its
# target failed to build. Each is reported under the name a run that builds would give it.
for source in sources:
    target = target_name(source)
    try:
        body = open(source, encoding="utf-8").read()
    except OSError:
        body = ""
    for name in re.findall(r"#\[test\]\s*\n\s*fn ([A-Za-z0-9_]+)\s*\(", body):
        if name not in reported.get(target, set()):
            add(target + "::" + name, target, "failure", "the case did not run", text[-4000:])
            unreported += 1
            saw_failure = True

# A run that failed with no failing case to account for it never got off the ground.
if status != 0 and not saw_failure:
    add(mode + "::did_not_run", mode, "failure", "the run did not complete", text[-4000:])
    unreported += 1

for key, value in (
    ("tests", total),
    ("failures", failures),
    ("skipped", skipped),
    ("errors", 0),
):
    element.set(key, str(value))
    suites.set(key, str(value))

ET.ElementTree(suites).write(out_path, encoding="UTF-8", xml_declaration=True)
print("wrote %s (%d cases, %d failed)" % (out_path, total, failures))
sys.exit(3 if unreported else 0)
PY
CONVERT_STATUS=$?

# If the report could not be written at all, write one that fails, so a broken run can never
# read as a clean one.
if [ ! -s "$OUTPUT_PATH" ] || ! grep -q '<testcase' "$OUTPUT_PATH"; then
    {
        printf '<?xml version="1.0" encoding="UTF-8"?>\n'
        printf '<testsuites tests="1" failures="1" errors="0" skipped="0">\n'
        printf '  <testsuite name="str0m::%s" tests="1" failures="1" errors="0" skipped="0">\n' "$MODE"
        printf '    <testcase classname="%s" name="%s::no_report">\n' "$MODE" "$MODE"
        printf '      <failure message="no test report was produced"><![CDATA[\n'
        tail -c 8000 "$LOG" | sed 's/]]>/]]]]><![CDATA[>/g'
        printf '\n]]></failure>\n'
        printf '    </testcase>\n'
        printf '  </testsuite>\n'
        printf '</testsuites>\n'
    } >"$OUTPUT_PATH"
    if [ "$CONVERT_STATUS" -eq 0 ]; then
        CONVERT_STATUS=4
    fi
fi

rm -rf "$WORK"

# Cargo's own failure wins, so a genuine failure is never masked. Otherwise a broken or
# incomplete report is itself a failure.
if [ "$STATUS" -eq 0 ] && [ "$CONVERT_STATUS" -ne 0 ]; then
    STATUS="$CONVERT_STATUS"
fi

exit "$STATUS"
