#!/bin/bash
#
# verify.sh — Görev sonu doğrulaması: tek ve artımlı derleme, yalnızca değişen yerin testleri.
#
# KULLANIM:
#   ./Tooling/Scripts/verify.sh quick [--no-cache]      # her görevde
#   ./Tooling/Scripts/verify.sh tests <Paket> [Hedef…]  # yalnızca verilen paketin/hedeflerin birim testleri
#   ./Tooling/Scripts/verify.sh ui <TestSınıfı>[/<test>] [...]   # yalnızca verilen UI testleri
#   ./Tooling/Scripts/verify.sh --help
#
# quick:
#   1. swiftlint + swift-format (App, OnsarjUITests, Packages/*/Sources, Packages/*/Tests).
#   2. Onsarj şeması, Debug, iOS 27 simülatörü için TEK derleme. Tüm yerel paketler burada bir kez derlenir.
#      DerivedData sabit bir klasördedir; ikinci çalıştırmadan itibaren derleme artımlıdır. `clean` yapılmaz,
#      paketler yeniden çözümlenmez.
#   3. Git'te değişen dosyalardan (yalnızca okuyan git komutları) değişen paketleri bulur ve yalnızca onların
#      birim testlerini koşar: Domain, Services, Core → `swift test` (Mac'te); Features, MapboxKit → yalnızca
#      değişen hedefleri içe aktaran test dosyalarındaki test grupları (`-only-testing`).
#      Önbellek: bir birim (Sources/<Hedef>, Tests/<TestHedefi>, Package.swift) içeriği değişmeden en son
#      testleri geçtiyse yeniden test edilmez; böylece commit edilmemiş eski değişiklikler her görevde tekrar
#      sınanmaz. `--no-cache` önbelleği yok sayar.
#   4. Her adımın süresi ve sonda tek satır özet.
#
# tests:
#   Domain | Services | Core: `swift test`; Hedef verilirse `swift test --filter <Hedef>` (test hedefi veya grup adı).
#   Features | MapboxKit: Hedef bir kaynak hedefiyse (ör. HomeMapFeature) onu içe aktaran test grupları;
#   değilse doğrudan test kimliği (ör. FeaturesTests/SearchModelTests). Hedef yoksa paketin tüm testleri.
#
# ui:
#   Uygulama derlemesini (quick ile aynı DerivedData) yeniden kullanır: build-for-testing (artımlı) +
#   test-without-building. Simülatörü açar, konum iznini verir ve açık bırakır. Sonuç paketi:
#   $DERIVED_DATA_ROOT/results/ui-last.xcresult (ekran görüntüleri: `xcrun xcresulttool export attachments`).
#
# NEDEN AYRI DERIVEDDATA KLASÖRLERİ: Features ve MapboxKit testleri yalnızca paketin kendi şemasında
# (`<Paket>-Package`) bulunur; uygulama şeması onları içermez ve proje dosyası değiştirilmez. Paket bağlamı ile
# uygulama bağlamı aynı DerivedData'yı paylaşınca birbirinin derlemesini geçersiz kılıyor (ölçüldü: değişiklik
# yokken uygulama derlemesi 3 sn'den 24 sn'ye çıktı). Bu yüzden her bağlam kendi sabit klasöründe artımlı derlenir.
#
# Yeni simülatör veya çalışma zamanı indirmez. Tek paketi ayrı derlemek gerekirse verify-ios.sh kullanılır.

set -euo pipefail

# ─── Ayarlar ───
# Kullanılacak iOS 27 simülatörü (CLAUDE.md 6.7). Bu adda yoksa iOS 27'deki ilk iPhone seçilir.
SIMULATOR_NAME="iPhone 17"
SIMULATOR_RUNTIME_PREFIX="com.apple.CoreSimulator.SimRuntime.iOS-27"
DERIVED_DATA_ROOT="$HOME/Library/Developer/Xcode/DerivedData/onsarj-verify"
BUNDLE_ID="com.onsarj.Onsarj"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"

STATE_DIR="$DERIVED_DATA_ROOT/state"
LOG_DIR="$DERIVED_DATA_ROOT/logs"
SWIFT_TEST_PACKAGES="Domain Services Core"
XCODE_TEST_PACKAGES="Features MapboxKit"
PACKAGE_FLAGS=(-skipPackageUpdates -disableAutomaticPackageResolution)

SUMMARY=()
FAILED=0
TOTAL_START=$SECONDS

# ─── Yardımcılar ───
usage() {
    sed -n '2,/^set -euo/p' "${BASH_SOURCE[0]}" | sed '$d' | sed 's/^# \{0,1\}//'
}
say()  { printf '\n\033[1m%s\033[0m\n' "$1"; }
ok()   { printf '  \033[32m✓\033[0m %s\n' "$1"; }
bad()  { printf '  \033[31m✗\033[0m %s\n' "$1"; }
die()  { printf '\033[31mHata:\033[0m %s\n' "$1" >&2; exit 2; }
clock() { printf '%d:%02d' $(($1 / 60)) $(($1 % 60)); }

# Adımı çalıştırır, süresini özete ekler; komutun sonucunu döndürür. Kullanım: step <özet adı> <komut…>
step() {
    local name="$1"; shift
    local start=$SECONDS
    if "$@" < /dev/null; then
        SUMMARY+=("$name $(clock $((SECONDS - start)))")
        return 0
    fi
    SUMMARY+=("$name ✗ $(clock $((SECONDS - start)))")
    FAILED=1
    return 1
}

print_summary() {
    local line="" item
    for item in "${SUMMARY[@]+"${SUMMARY[@]}"}"; do line+="$item · "; done
    line+="toplam $(clock $((SECONDS - TOTAL_START)))"
    say "Özet"
    printf '%s\n' "$line"
}

# Komutun çıktısını günlüğe yazar; başarılıysa tek satır, değilse yalnızca hata satırları.
# Kullanım: run_logged <günlük adı> <başarı metni> <hata süzgeci (grep -E)> <komut…>
run_logged() {
    local log="$LOG_DIR/$1.log" label="$2" filter="$3"; shift 3
    if "$@" > "$log" 2>&1; then
        ok "$label"
        return 0
    fi
    bad "$label — günlük: $log"
    grep -E "$filter" "$log" | grep -v 'IDERunDestination' | sort -u | head -40 || true
    return 1
}

# ─── Simülatör ───
SIM_ID=""
resolve_simulator() {
    SIM_ID=$(xcrun simctl list devices available -j | python3 -I -c '
import json, sys
name, prefix = sys.argv[1], sys.argv[2]
devices = json.load(sys.stdin)["devices"]
iphones = [d for runtime, ds in sorted(devices.items()) if runtime.startswith(prefix)
           for d in ds if d["name"].startswith("iPhone")]
match = [d for d in iphones if d["name"] == name] or iphones
print(match[0]["udid"] if match else "")
' "$SIMULATOR_NAME" "$SIMULATOR_RUNTIME_PREFIX")
    [[ -n "$SIM_ID" ]] || die "iOS 27 iPhone simülatörü bulunamadı ($SIMULATOR_RUNTIME_PREFIX). Betik simülatör veya çalışma zamanı indirmez; Xcode'dan bir iOS 27 iPhone simülatörü oluşturun."
}

# ─── Derleme ───
app_build() {
    run_logged "app-$1" "Onsarj ($1)" 'error:|BUILD FAILED|\*\* .* FAILED' \
        xcodebuild "$1" -project Onsarj.xcodeproj -scheme Onsarj -configuration Debug \
        -destination "id=$SIM_ID" -derivedDataPath "$DERIVED_DATA_ROOT/App" "${PACKAGE_FLAGS[@]}" -quiet
}

lint() {
    local result=0
    run_logged lint-swiftlint "swiftlint" '.' swiftlint lint --strict --quiet || result=1
    # shellcheck disable=SC2046
    run_logged lint-swift-format "swift-format" '.' swift format lint --strict --configuration .swift-format \
        --recursive App OnsarjUITests $(ls -d Packages/*/Sources Packages/*/Tests) || result=1
    return $result
}

# ─── Test planı (değişen birimler → testler) ───
# Alt komutlar:
#   plan <no-cache 0|1>        değişen paketleri ve test kimliklerini yazar: "<paket>\t<kimlik kimlik…>"
#                              ("*" = paketin tüm testleri); geçince kaydedilecek parmak izlerini bekletir.
#   commit <paket>             paketin bekleyen parmak izlerini "testleri geçti" olarak kaydeder.
#   ids <paket> <hedef…>       kaynak hedeflerini test kimliklerine çevirir (tests kipi).
PLANNER='
import hashlib, json, os, re, subprocess, sys

STATE = os.environ["STATE_DIR"]
PASSED = os.path.join(STATE, "passed.json")
SWIFT = os.environ["SWIFT_TEST_PACKAGES"].split()
XCODE = os.environ["XCODE_TEST_PACKAGES"].split()

def git(*args):
    return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout

def changed_paths():
    paths = set()
    for line in git("status", "--porcelain", "-uall").splitlines():
        path = line[3:]
        paths.update(p.strip().strip("\"") for p in path.split(" -> "))
    paths.update(p for p in git("diff", "--name-only", "HEAD").splitlines() if p)
    return sorted(paths)

def unit_of(path):
    parts = path.split("/")
    if len(parts) < 3 or parts[0] != "Packages":
        return None
    package = parts[1]
    if parts[2] in ("Package.swift", "Package.resolved"):
        return package, "Package.swift"
    if parts[2] in ("Sources", "Tests") and len(parts) >= 5:
        return package, parts[2] + "/" + parts[3]
    return None

def fingerprint(package, unit):
    target = "Packages/%s/%s" % (package, unit)
    files = sorted(f for f in git("ls-files", "-co", "--exclude-standard", "--", target).splitlines() if f)
    digest = hashlib.sha256()
    for f in files:
        digest.update(f.encode())
        if os.path.isfile(f):
            with open(f, "rb") as handle:
                digest.update(hashlib.sha256(handle.read()).digest())
    return digest.hexdigest()

TOP_LEVEL = re.compile(r"^(?:public |internal |private |fileprivate )?(?:final )?(?:struct|class|enum|actor|extension) (\w+)", re.M)

def suites(path):
    text = open(path, encoding="utf-8").read()
    found = []
    decls = list(TOP_LEVEL.finditer(text))
    for i, decl in enumerate(decls):
        body = text[decl.end(): decls[i + 1].start() if i + 1 < len(decls) else len(text)]
        is_type = not decl.group(0).split()[-2] == "extension"
        if is_type and ("@Test" in body or re.search(r"func test\w*\(", body)):
            found.append(decl.group(1))
    return found

def test_files(package):
    root = "Packages/%s/Tests" % package
    for target in sorted(os.listdir(root)):
        folder = os.path.join(root, target)
        if os.path.isdir(folder):
            for name in sorted(os.listdir(folder)):
                if name.endswith(".swift"):
                    yield target, os.path.join(folder, name)

def ids_for_source_target(package, target):
    pattern = re.compile(r"^\s*(?:@testable\s+)?import\s+%s\s*$" % re.escape(target), re.M)
    ids = []
    for test_target, path in test_files(package):
        if pattern.search(open(path, encoding="utf-8").read()):
            ids += ["%s/%s" % (test_target, s) for s in suites(path)]
    return ids

def test_targets(package):
    return sorted({t for t, _ in test_files(package)})

def ids_for_units(package, units, changed):
    ids = set()
    for unit in units:
        if unit == "Package.swift":
            return ["*"]
        kind, name = unit.split("/", 1)
        if kind == "Sources":
            ids.update(ids_for_source_target(package, name))
        else:
            for path in changed:
                if path.startswith("Packages/%s/Tests/%s/" % (package, name)) and os.path.isfile(path):
                    found = suites(path)
                    ids.update("%s/%s" % (name, s) for s in found) if found else ids.add(name)
    whole = {i for i in ids if "/" not in i}
    return sorted(i for i in ids if i in whole or i.split("/")[0] not in whole)

def load_passed():
    return json.load(open(PASSED)) if os.path.exists(PASSED) else {}

def plan(no_cache):
    changed = changed_paths()
    passed = {} if no_cache else load_passed()
    by_package = {}
    for path in changed:
        unit = unit_of(path)
        if unit:
            by_package.setdefault(unit[0], set()).add(unit[1])
    for package in sorted(by_package):
        if package not in SWIFT + XCODE:
            continue
        prints = {u: fingerprint(package, u) for u in sorted(by_package[package])}
        stale = [u for u, fp in prints.items() if passed.get("%s:%s" % (package, u)) != fp]
        if not stale:
            print("%s\t-" % package)
            continue
        if package in SWIFT:
            ids = ["*"]
        else:
            ids = ids_for_units(package, stale, changed)
        with open(os.path.join(STATE, "pending-%s.json" % package), "w") as handle:
            json.dump({"%s:%s" % (package, u): prints[u] for u in stale}, handle)
        print("%s\t%s" % (package, " ".join(ids) if ids else "!"))

def commit(package):
    pending = os.path.join(STATE, "pending-%s.json" % package)
    if not os.path.exists(pending):
        return
    passed = load_passed()
    passed.update(json.load(open(pending)))
    json.dump(passed, open(PASSED, "w"), indent=1, sort_keys=True)
    os.remove(pending)

command = sys.argv[1]
if command == "plan":
    plan(sys.argv[2] == "1")
elif command == "commit":
    commit(sys.argv[2])
elif command == "ids":
    package = sys.argv[2]
    sources = "Packages/%s/Sources" % package
    for target in sys.argv[3:]:
        if os.path.isdir(os.path.join(sources, target)):
            print("\n".join(ids_for_source_target(package, target)))
        else:
            print(target)
elif command == "targets":
    print("\n".join(test_targets(sys.argv[2])))
'
planner() {
    STATE_DIR="$STATE_DIR" SWIFT_TEST_PACKAGES="$SWIFT_TEST_PACKAGES" XCODE_TEST_PACKAGES="$XCODE_TEST_PACKAGES" \
        python3 -I -c "$PLANNER" "$@"
}

# ─── Testler ───
# swift test (Mac). Ek argümanlar `--filter` olarak geçer.
swift_tests() {
    local package="$1"; shift
    local args=() filter
    for filter in "$@"; do args+=(--filter "$filter"); done
    if (cd "Packages/$package" && swift test "${args[@]+"${args[@]}"}") > "$LOG_DIR/tests-$package.log" 2>&1; then
        ok "$package: $(grep -E 'Test run with' "$LOG_DIR/tests-$package.log" | sed 's/^[^T]*//' | paste -sd ';' -)"
        return 0
    fi
    bad "$package — günlük: $LOG_DIR/tests-$package.log"
    grep -E '✘|error:|failed' "$LOG_DIR/tests-$package.log" | head -40 || true
    return 1
}

# Paket şemasıyla, paketin kendi sabit DerivedData'sında: build-for-testing + test-without-building.
# Kimlik verilmezse paketin tüm testleri.
xcode_tests() {
    local package="$1"; shift
    local data="$DERIVED_DATA_ROOT/$package" only=() id
    for id in "$@"; do only+=("-only-testing:$id"); done
    # SPM, birden çok ürünü olan pakette "<Paket>-Package" şemasını üretir; tek ürünlüde şema paketin adıdır.
    local scheme="$package-Package"
    [[ $(grep -c '\.library(' "Packages/$package/Package.swift") -gt 1 ]] || scheme="$package"
    local common=(-scheme "$scheme" -destination "id=$SIM_ID" -derivedDataPath "$data" "${PACKAGE_FLAGS[@]}")
    (cd "Packages/$package" && run_logged "tests-$package-build" "$package test derlemesi" \
        'error:|BUILD FAILED|\*\* .* FAILED' xcodebuild build-for-testing "${common[@]}" -quiet) || return 1
    local log="$LOG_DIR/tests-$package.log"
    if (cd "Packages/$package" && xcodebuild test-without-building "${common[@]}" "${only[@]+"${only[@]}"}") \
        > "$log" 2>&1; then
        ok "$package: $(grep -E 'Test run with|Executed [0-9]+ tests?' "$log" | grep -v 'Executed 0 tests' | tail -1 | sed 's/^[^TE]*//')"
        return 0
    fi
    bad "$package — günlük: $log"
    grep -E '✘|error:|failed|Failing tests' "$log" | grep -v 'IDERunDestination' | head -40 || true
    return 1
}

package_tests() {
    local package="$1"; shift
    if [[ " $SWIFT_TEST_PACKAGES " == *" $package "* ]]; then
        swift_tests "$package" "$@"
    else
        xcode_tests "$package" "$@"
    fi
}

# ─── Kipler ───
mode_quick() {
    local no_cache=0
    case "${1:-}" in
        "") ;;
        --no-cache) no_cache=1 ;;
        *) die "quick için bilinmeyen seçenek: $1" ;;
    esac
    resolve_simulator

    say "1. Lint"
    step lint lint || true

    say "2. Derleme (Onsarj, Debug, $SIMULATOR_NAME)"
    step build app_build build || true
    if [[ $FAILED -ne 0 ]]; then
        print_summary
        exit 1
    fi

    say "3. Değişen paketlerin testleri"
    local plan_output package ids
    plan_output=$(planner plan "$no_cache")
    if [[ -z "$plan_output" ]]; then
        printf '  Değişen paket yok; test adımı atlandı.\n'
    fi
    while IFS=$'\t' read -r package ids <&3; do
        [[ -z "$package" ]] && continue
        case "$ids" in
            -) printf '  %s: değişen birimler en son bu içerikle testleri geçti; atlandı.\n' "$package"; continue ;;
            !) printf '  %s: değişen hedeflerin testi yok.\n' "$package"; planner commit "$package"; continue ;;
            \*) ids="" ;;
        esac
        # shellcheck disable=SC2086
        if step "tests($package)" package_tests "$package" $ids; then
            planner commit "$package"
        fi
    done 3<<< "$plan_output"

    print_summary
    exit $FAILED
}

mode_tests() {
    local package="${1:-}"
    [[ -n "$package" ]] || die "Paket adı gerekli. Seçenekler: $SWIFT_TEST_PACKAGES $XCODE_TEST_PACKAGES"
    [[ " $SWIFT_TEST_PACKAGES $XCODE_TEST_PACKAGES " == *" $package "* ]] \
        || die "Bilinmeyen paket: $package. Seçenekler: $SWIFT_TEST_PACKAGES $XCODE_TEST_PACKAGES"
    shift
    local ids=("$@")
    if [[ " $XCODE_TEST_PACKAGES " == *" $package "* ]]; then
        resolve_simulator
        if [[ ${#ids[@]} -gt 0 ]]; then
            local mapped
            mapped=$(planner ids "$package" "${ids[@]}")
            [[ -n "$mapped" ]] || die "Verilen hedefler için test bulunamadı: ${ids[*]}"
            # shellcheck disable=SC2206
            ids=($mapped)
        fi
    fi
    say "Testler: $package ${ids[*]+"${ids[*]}"}"
    step "tests($package)" package_tests "$package" "${ids[@]+"${ids[@]}"}" || true
    print_summary
    exit $FAILED
}

mode_ui() {
    [[ $# -gt 0 ]] || die "En az bir UI test sınıfı gerekli (ör. HomeMapButtonsPresentationTests)."
    resolve_simulator
    say "Simülatör: $SIMULATOR_NAME ($SIM_ID)"
    xcrun simctl bootstatus "$SIM_ID" -b > /dev/null
    xcrun simctl privacy "$SIM_ID" grant location "$BUNDLE_ID" > /dev/null 2>&1 || true

    say "1. Test derlemesi (artımlı)"
    step build app_build build-for-testing || true
    if [[ $FAILED -ne 0 ]]; then
        print_summary
        exit 1
    fi

    say "2. UI testleri"
    local only=() test result="$DERIVED_DATA_ROOT/results/ui-last.xcresult"
    for test in "$@"; do only+=("-only-testing:OnsarjUITests/$test"); done
    mkdir -p "$(dirname "$result")"
    rm -rf "$result"
    step "ui" run_logged ui "UI testleri: $* (sonuç: $result)" '✘|error:|failed|XCTAssert' \
        xcodebuild test-without-building -project Onsarj.xcodeproj -scheme Onsarj \
        -destination "id=$SIM_ID" -derivedDataPath "$DERIVED_DATA_ROOT/App" "${PACKAGE_FLAGS[@]}" \
        "${only[@]}" -parallel-testing-enabled NO -collect-test-diagnostics never -resultBundlePath "$result" || true
    print_summary
    exit $FAILED
}

# ─── Giriş ───
mkdir -p "$STATE_DIR" "$LOG_DIR"
case "${1:-}" in
    quick) shift; mode_quick "$@" ;;
    tests) shift; mode_tests "$@" ;;
    ui) shift; mode_ui "$@" ;;
    -h|--help|help) usage ;;
    "") usage; exit 2 ;;
    *) printf 'Bilinmeyen kip: %s\n\n' "$1" >&2; usage; exit 2 ;;
esac
