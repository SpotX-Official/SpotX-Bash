#!/usr/bin/env bash

buildVer="1.3.13.2972.g6a2b09afd11e"
rollbackVer="1.3.12.2781.g1dd5c2566d12"

latestB_X="777"
latestB_A="777"
rollbackB_X="689"
rollbackB_A="689"

clr='\033[0m'
green='\033[0;32m'
red='\033[0;31m'
yellow='\033[0;33m'

command -v perl >/dev/null || { echo -e "\n${red}Error:${clr} perl command not found.\nInstall perl on your system then try again.\n" >&2; exit 1; }

case $(uname | tr '[:upper:]' '[:lower:]') in
  darwin*) platformType='macOS' ;;
        *) platformType='Linux' ;;
esac

runtime_state_init() {
  unset ZIP ZIPOPT UNZIP UNZIPOPT
  unset macRecoveryDir macRecoveryTarget macRecoveryReady macRecoveryIdentity macRecoveryOriginal \
    macRecoveryCommitted macRecoveryFingerprint macRecoveryCandidateIdentity macWriteProbe \
    macInstallTemp macInstallTarget macInstallSource workDir debTempDir spaTempDir xpuiTempCreated \
    targetAppPath targetAppBinary targetAppBak targetXpuiPath targetXpuiSpa targetXpuiBak \
    protectedInstall stagedInstall cleanAB detectedClientVer backupBuild backupCreated clientLockPaths clientLockTargets
  runtimePid=$$
  runtimeToken=$(perl -e 'open my $f, "<", "/dev/urandom" or die $!; read($f, my $s, 24) == 24 or die $!; print unpack "H*", $s') || exit 1
  clientLockPaths=()
  clientLockTargets=()
}
runtime_state_init

show_help() {
  echo -e \
"Options:
-B, --blockupdates     : block client auto-updates [macOS]
-c, --clearcache       : clear client app cache
-d, --devmode          : enable developer mode
-e, --noexp            : exclude all experimental features
-f, --force            : force SpotX-Bash to run
-h, --hide             : hide non-music on home screen
--help                 : print this help message
-i, --interactive      : enable interactive mode
--installdeb           : install latest client deb pkg on APT-based distros [Linux]
--installmac           : install latest supported client version [macOS]
-l, --lyricsbg         : set lyrics background color to black
--nocolor              : remove colors from SpotX-Bash output
--noninteractive       : skip prompts (authorize required sudo access in advance)
-o, --oldui            : use old home screen UI
-p, --premium          : paid premium-tier subscriber
-P <path>              : set path to client
--rollback             : install previous supported client version [macOS]
-S, --skipcodesign     : skip codesigning [macOS]
--stable               : use with '--installdeb' for stable branch [Linux]
--uninstall            : uninstall SpotX-Bash
-v, --version          : print SpotX-Bash version
"
}

latestA_X=$(printf "%s" \
  "eyJpc3MiOiJzY2RuLXVybC1zaWduZXIiLCJleHAiOjE3OTk0MjU2ODQsIm5iZiI6" \
  "MTc5NjgzMzY4NCwicGF0aCI6Ii91cGdyYWRlL2NsaWVudC9vc3gteDg2XzY0L3Nw" \
  "b3RpZnktYXV0b3VwZGF0ZS0xLjMuMTMuMjk3Mi5nNmEyYjA5YWZkMTFlLTc3Ny50" \
  "YnoifQ.CaKg1MIPoW36lBLR2nZqMZ6FgKp2p8ie9uQKP7G7sc6GrLpQTImdTKN4m" \
  "3RsQnixZPWK13r7W8Zk2K295iGBLW8NIjLBOhAEAxhFTRhWp6LGTNv1mMz26FFol" \
  "gCf9GDq_9zunAPpFKIKHogFl9BprOqEoswYuykw0RelCnGlF2IDWz1DoqCL3GmEb" \
  "u0zSkFrNA_WnX2q8UgKZ0Wdfwk1lUsKEBYpeUTdSuftBIobp_wZ5hkfD0tSN9FzL" \
  "5w8okVnlkeThwUp3E7T2LMyX25pWtOv57giNjvx1cZbDszqsQJFN7bYkSJ7Lcsjt" \
  "THQovR740Be-U65YIKDGbycWyroqg")
latestA_A=$(printf "%s" \
  "eyJpc3MiOiJzY2RuLXVybC1zaWduZXIiLCJleHAiOjE3OTk0MjU2ODMsIm5iZiI6" \
  "MTc5NjgzMzY4MywicGF0aCI6Ii91cGdyYWRlL2NsaWVudC9vc3gtYXJtNjQvc3Bv" \
  "dGlmeS1hdXRvdXBkYXRlLTEuMy4xMy4yOTcyLmc2YTJiMDlhZmQxMWUtNzc3LnRi" \
  "eiJ9.ln4DevMBpnimHtxvR_VdHyNYpI9DTLpAEj9cIKh1gjKKQul3zCQacikTvOt" \
  "F5e6ksPFSEDoJXfTlx-daOkE1LSlitE9zweOx9GIGDKw2Z_DWcSNQr1bGCg26ejg" \
  "y14iTHzKNflyMKdm7QMsX-KXD7NakQzt0xyl7L26CN8T-UG1j-MOvD8f5rUwN7Dk" \
  "B-WfAr_RvZjFOcx5KkC1xkKG3yR4ukigSe0I-KwUIXJOxsb3OTxqPmFE3IXZceQR" \
  "f5SaxRE-yUCSBl7B785bW7sj6Zmnzqb0PTcoO0GcfVfTAQ6KpxkGOmxuiW4HJslo" \
  "dZgmoWILwBmIPHk2K6sJAY86HoQ")
rollbackA_X=$(printf "%s" \
  "eyJpc3MiOiJzY2RuLXVybC1zaWduZXIiLCJleHAiOjE3OTk0MDIyODQsIm5iZiI6" \
  "MTc5NjgxMDI4NCwicGF0aCI6Ii91cGdyYWRlL2NsaWVudC9vc3gteDg2XzY0L3Nw" \
  "b3RpZnktYXV0b3VwZGF0ZS0xLjMuMTIuMjc4MS5nMWRkNWMyNTY2ZDEyLTY4OS50" \
  "YnoifQ.bXg7xRms-ZAiByWSHuk7-bn9d0prluOf5-1kZvAb9xY_s5xAKdWn-FQqd" \
  "vxV81pWq1QKxeeBYy5MiI2AduB7jD5p2qPDE9xyBmzrrtAyOcw2LiQdQsttf7MoV" \
  "4MxDbLCnnUPcQ0dRzyepWZmDM1U9neVs0kiDmx07Ya8Dl6t9MgRJDiZYvo-Rxhww" \
  "HAJT0ITiTiall-1mhnrrq85mDApfFHi_khutVP6t6ozcv3meJx-c3cJxJlBy1gcX" \
  "IgbAHxbi9HV0oZBVRkQUhKDlHOp2B9kHhq2wYe875AJyEfhE6jHsolyPQPcOWhEW" \
  "PjiLKcBfq1Xhpg12TrNBcpsoDnLfQ")
rollbackA_A=$(printf "%s" \
  "eyJpc3MiOiJzY2RuLXVybC1zaWduZXIiLCJleHAiOjE3OTk0MDIyODMsIm5iZiI6" \
  "MTc5NjgxMDI4MywicGF0aCI6Ii91cGdyYWRlL2NsaWVudC9vc3gtYXJtNjQvc3Bv" \
  "dGlmeS1hdXRvdXBkYXRlLTEuMy4xMi4yNzgxLmcxZGQ1YzI1NjZkMTItNjg5LnRi" \
  "eiJ9.EXy2SKg2i71M6kgGEncy_4aPf22i3tpB2OLnN_mpbTx9iN40e5PYHAJno9j" \
  "Y5g6vT38q0UEsjuUF1tpMkh1ygNNHhHD1vrMtcsZfdkd4IqbKpy94PBLqqUHFK0M" \
  "hQBQKKxnGaWgNR3fF1_QZ2vvCNqcyAbGAnsTadVPKgxtyEZVkqx5VqtMPgNygfmG" \
  "b2lQsqtk3WvTkUu-xN8_kioY0cSJtzbpmYSrpmb-5Zg86WYGqZZ8r7rPVJCVNh-m" \
  "XATPKyFx3IkQVla_cd4_fZ-C1-wr97BUFWzt33Q0w6hXfOcf2j3O0ki6C4RxTtcd" \
  "c-WmYvOXcaPqHIOk4-yPcr0BnQQ")

unsupportedInstallOption=''
while getopts ':BcdefF:hilopP:SvV-:' flag; do
  case "${flag}" in
    -)
      case "${OPTARG}" in
        blockupdates) [[ "${platformType}" == "macOS" ]] && blockUpdates='true' ;;
        clearcache) clearCache='true' ;;
        debug) debug='true' ;;
        devmode) devMode='true' ;;
        force) forceSpotx='true' ;;
        help) show_help; exit 0 ;;
        hide) hideNonMusic='true' ;;
        installdeb) [[ "${platformType}" == "Linux" ]] && installDeb='true' || unsupportedInstallOption="${OPTARG}" ;;
        installmac) [[ "${platformType}" == "macOS" ]] && installMac='true' || unsupportedInstallOption="${OPTARG}" ;;
        interactive) interactiveMode='true'; interactiveRequested='true' ;;
        logo) logoVar='true' ;;
        lyricsbg) lyricsBg='true' ;;
        nocolor) unset clr green red yellow ;;
        noninteractive) nonInteractive='true' ;;
        noexp) excludeExp='true' ;;
        oldui) oldUi='true' ;;
        premium) paidPremium='true' ;;
        rollback) [[ "${platformType}" == "macOS" ]] && { rollback='true'; installMac='true'; } || unsupportedInstallOption="${OPTARG}" ;;
        skipcodesign) [[ "${platformType}" == "macOS" ]] && skipCodesign='true' ;;
        stable) [[ "${platformType}" == "Linux" ]] && stableVar='true' ;;
        uninstall) uninstallSpotx='true' ;;
        version) verPrint='true' ;;
        $(date +"%y%d%m%H:%M")) t='true' ;;
        *) echo -e "${red}Error:${clr} '--""${OPTARG}""' not supported\n\n$(show_help)\n" >&2; exit 1 ;;
      esac ;;
    B) [[ "${platformType}" == "macOS" ]] && blockUpdates='true' ;;
    c) clearCache='true' ;;
    d) devMode='true' ;;
    e) excludeExp='true' ;;
    f) forceSpotx='true' ;;
    F) [[ -n "${OPTARG}" ]] || { echo -e "${red}Error:${clr} '-F' requires a non-empty client version.\n" >&2; exit 1; }
       forceVer="${OPTARG}"; clientVer="${forceVer}" ;;
    h) hideNonMusic='true' ;;
    i) interactiveMode='true'; interactiveRequested='true' ;;
    l) lyricsBg='true' ;;
    o) oldUi='true' ;;
    p) paidPremium='true' ;;
    P) p="${OPTARG}"; installPath="${p}"; installOutput=$(echo "${installPath}" | perl -pe 's|^$ENV{HOME}|~|') ;;
    S) [[ "${platformType}" == "macOS" ]] && skipCodesign='true' ;;
    v) verPrint='true' ;;
    V) echo -e "${red}Error:${clr} '-V' is no longer supported. Use '--installmac' for latest or '--rollback' for previous build.\n" >&2; exit 1 ;;
    \?) echo -e "${red}Error:${clr} '-""${OPTARG}""' not supported\n\n$(show_help)\n" >&2; exit 1 ;;
    :) echo -e "${red}Error:${clr} '-""${OPTARG}""' requires additional argument\n\n$(show_help)\n" >&2; exit 1 ;;
  esac
done

((OPTIND > $#)) || {
  printf "%bError:%b Unexpected argument %q. See '--help' for usage.\n\n" "${red}" "${clr}" "${!OPTIND}" >&2
  exit 1
}
[[ "${unsupportedInstallOption}" && -z "${verPrint}" && -z "${logoVar}" ]] && {
  printf "%bError:%b '--%s' is not supported on %s.\n\n" "${red}" "${clr}" "${unsupportedInstallOption}" "${platformType}" >&2
  exit 1
}
[[ "${interactiveRequested}" && "${nonInteractive}" ]] && {
  echo -e "${red}Error:${clr} '--interactive' and '--noninteractive' cannot be used together.\n" >&2
  exit 1
}

gVer=$(echo "==QP9EkW0VzUS5kUVFlRKFDT1x2VZRXOplld41WW2dmMjhmSVxUWSNjY35UMMNnRXFmas1mWtlTVMllUzI2dOFDT0ljMZVXSXR2bShVYulTeMZTTINGMShUY" | rev | base64 --decode | base64 --decode)
sxbVer=$(echo ${buildVer} | perl -ne '/(.*)\./ && print "$1"')
verCk=$(printf "%s" \
  "9QzRYNGayMGaKdUZwkzRjpXODplb1k3YwJ0QRdWVHJWaGdkYwZUbkhmQ5NGcCNl" \
  "Z5hnMZdjUplUOW1GZwh3aZRjTzU2aJNlZ1Z1ValHZyU2aBlmY2xmMjlnVtZVd4ZE" \
  "W1F1VaBjRHpFMWNjYn1EWhd2ZyMGaKVFTZJ1MidnTGlUb5cUS1lzVhpnSYplMCl3" \
  "Ywh2RWdGMuN2cOJTZr9meaVHbtJWeGJjV5Q2MiNHeXpVN0hkS" \
  | rev | base64 --decode | base64 --decode)
ver() { echo "$@" | perl -lane 'printf "%d%03d%04d%05d\n", split(/\./, $_), (0)x4'; }
ver_check() {
  local sxbLive
  [[ "${SPOTX_BUILD_MODE}" ]] && sxbLive="${buildVer}" || sxbLive=$(
    set -o pipefail
    curl -q -fsL --max-time 3 "${gVer}" 2>/dev/null | perl -ne 'print $1 if /(\d+\.\d+\.\d+\.\d+\.g[0-9a-f]+)/ && !$seen++'
  ) || return 0
  [[ -n "${sxbLive}" ]] && (($(ver "${sxbVer}") > $(ver "1.1.0.0") && $(ver "${sxbVer}") < $(ver "${sxbLive}"))) && echo -e "$(eval echo "${verCk}")"
}
[[ "${verPrint}" ]] && { echo -e "SpotX-Bash version ${sxbVer}\n"; ver_check; exit 0; }

echo
echo "████╗███╗  ███╗ █████╗█╗  █╗  ███╗  ██╗ ████╗█╗ █╗"
echo "█╔══╝█╔═█╗█╔══█╗╚═█╔═╝╚█╗█╔╝  █╔═█╗█╔═█╗█╔══╝█║ █║"
echo "████╗███╔╝█║  █║  █║   ╚█╔╝██╗███╔╝████║████╗████║"
echo "╚══█║█╔═╝ █║  █║  █║   █╔█╗╚═╝█╔═█╗█╔═█║╚══█║█╔═█║"
echo "████║█║   ╚███╔╝  █║  █╔╝ █╗  ███╔╝█║ █║████║█║ █║"
echo "╚═══╝╚╝    ╚══╝   ╚╝  ╚╝  ╚╝  ╚══╝ ╚╝ ╚╝╚═══╝╚╝ ╚╝"
echo 
[[ "${logoVar}" ]] && exit 0

command -v unzip >/dev/null || { echo -e "\n${red}Error:${clr} unzip command not found.\nInstall unzip on your system then try again.\n" >&2; exit 1; }
command -v zip >/dev/null || { echo -e "\n${red}Error:${clr} zip command not found.\nInstall zip on your system then try again.\n" >&2; exit 1; }

macos_requirements_check() {
  (("${OSTYPE:6:2}" < 15)) && {
    echo -e "\n${red}Error:${clr} OS X 10.11+ required\n" >&2
    exit 1
  }
  [[ -z "${skipCodesign+x}" ]] && {
    [[ -x /usr/bin/codesign ]] || {
      echo -e "\n${red}Error:${clr} codesign command not found.\nInstall Xcode Command Line Tools then try again.\n\nEnter the following command in Terminal to install:\n${yellow}xcode-select --install${clr}\n" >&2
      exit 1
    }
  }
}

macos_set_version() {
  unset legacyMac legacyMaxVer versionVar
  macOSVer=$(SYSTEM_VERSION_COMPAT=0 sw_vers -productVersion 2>/dev/null) || macOSVer=''
  [[ "${macOSVer}" =~ ^[1-9][0-9]*(\.[0-9]+){0,2}$ ]] || macOSVer=''
  [[ "${macOSVer}" == *.*.* ]] && macOSVer=${macOSVer%.*}
  [[ "${debug}" ]] && echo -e "${green}Debug:${clr} macOS version: ${macOSVer:-unknown}"
  [[ "${macOSVer}" == 10.* ]] || macOSVer=${macOSVer%%.*}
  [[ "${macOSVer}" == "10.11" || "${macOSVer}" == "10.12" ]] && { legacyMac="10.11-12"; legacyMaxVer="1.1.89.862"; return; }
  [[ "${macOSVer}" == "10.13" || "${macOSVer}" == "10.14" ]] && { legacyMac="10.13-14"; legacyMaxVer="1.2.20.1218"; return; }
  [[ "${macOSVer}" == "10.15" ]] && { legacyMac="10.15"; legacyMaxVer="1.2.37.701"; return; }
  [[ "${macOSVer}" == "11" ]] && { legacyMac="11"; legacyMaxVer="1.2.66.447"; return; }
  [[ "${macOSVer}" == "12" ]] && { legacyMac="12"; legacyMaxVer="1.2.98.301"; return; }
  [[ "${macOSVer}" && "${macOSVer}" != *.* ]] && (( macOSVer >= 13 )) || return 0
  [[ "${rollback}" ]] && versionVar="${rollbackVer}" || versionVar="${buildVer}"
}

macos_legacy_notice() {
  local reason="${1}"
  [[ "${reason}" == "toohigh" ]] && { echo -e "\n${red}Error:${clr} v${clientVer} not supported on macOS ${macOSVer} (max: ${legacyMaxVer}).\nInstall a compatible Spotify version manually, then re-run SpotX-Bash.\n" >&2; exit 1; }
  local notice="Automatic Spotify installation is unavailable on macOS ${macOSVer}.\nInstall a compatible Spotify version manually (max: ${legacyMaxVer}), then re-run SpotX-Bash."
  [[ "${installMac}" ]] && { echo -e "\n${red}Error:${clr} ${notice}\n" >&2; exit 1; }
  echo -e "\n${yellow}Warning:${clr} ${notice}\n"
  exit 0
}

macos_set_path() {
  [[ -z "${installPath+x}" ]] && {
    appPath="/Applications/Spotify.app"
    [[ -d "${HOME}${appPath}" ]] && {
      installPath="${HOME}/Applications"
      installOutput=$(echo "${installPath}" | perl -pe 's|^$ENV{HOME}|~|')
      return
    }
    [[ -d "${appPath}" ]] && {
      installPath="/Applications"
      installOutput="${installPath}"
      return
    }
    interactiveMode='true'
    notInstalled='true'
    installPath="/Applications"
    installOutput="${installPath}"
    echo -e "\n${yellow}Warning:${clr} Client not found. Starting interactive mode...\n" >&2
  } || {
    [[ -z "${installPath}" || "${installPath}" == /* ]] || installPath="${PWD}/${installPath}"
    [[ -d "${installPath}/Spotify.app" ]] || {
      echo -e "${red}Error:${clr} Spotify.app not found in the path set by '-P'.\nConfirm the directory and try again.\n" >&2
      exit 1
    }
  }
}

macos_autoupdate_check() {
  [[ "${SPOTX_BUILD_MODE}" ]] && return 0
  local autoupdatePath="${1:-${HOME}/Library/Application Support/Spotify/PersistentCache/Update}" contents
  [[ -d "${autoupdatePath}" ]] || return 0
  contents=$(ls -A "${autoupdatePath}" 2>&1) || { printf '%s\n' "${contents}" >&2; return 1; }
  [[ -n "${contents}" ]] || return 0
  stop_client || return 1
  rm -rf "${autoupdatePath}" && [[ ! -e "${autoupdatePath}" && ! -L "${autoupdatePath}" ]] || {
    printf '\n%bError:%b Could not remove the pending Spotify update: %s\n' "${red}" "${clr}" "${autoupdatePath}" >&2
    return 1
  }
  echo -e "${green}Notice:${clr} Deleted stock auto-update file waiting to be installed"
}

macos_client_arch() {
  case "$(LC_ALL=C /usr/bin/file -b "${appBinary}" 2>/dev/null | LC_ALL=C /usr/bin/tr '[:upper:]' '[:lower:]')" in
    "mach-o 64-bit executable arm64") archVar="arm64" ;;
    "mach-o 64-bit executable x86_64") archVar="x86_64" ;;
    *) archVar="" ;;
  esac
  [[ "${archVar}" ]] || {
    echo -e "${red}Error:${clr} Client architecture not supported or could not be detected.\nConfirm the selected client is a readable macOS ARM64 or Intel Spotify installation.\n" >&2
    exit 1
  }
  [[ "${installMac}" && "${archVar}" != "${hostArch}" ]] && {
    echo -e "${red}Error:${clr} Downloaded Spotify is ${archVar}, but this Mac requires ${hostArch}.\n" >&2
    exit 1
  }
  snapshotBinary="${appPath}/Contents/Frameworks/Chromium Embedded Framework.framework/Resources/v8_context_snapshot.${archVar}.bin"
  [[ "${debug}" ]] && echo -e "${green}Debug:${clr} ${archVar} client detected"
}

macos_prepare() {
  local cpu
  local tbzTpl=$(printf "%s" \
    "pBDShBjVYl1Rw5WWwQHSKV3aqNFRaZ0V3R3VTJzawElaWpWV1xGMjpEbtRFertWZ" \
    "W5EbTBXOVFmaktWWvBHMR1EbXZVVWZkV1MnMVVjTYZ1VwtmV2YkVN5GcYVlSKZkU" \
    "WZleZZjUsF1UaZVVwATRWBlUFRmRaZ1UPhnMWZFbUJlVSx2UwlTVhJFZWlVewVVZ" \
    "sFDRhBjVYlVb5oWZpJlbMljUHJGcW5WU2o0RkdjUTxUOKhVWXVjMiBnTuNGbaNTZ" \
    "rBzUaBjRHp1dWNjYwYFWZR3aupFcSNjY350MMlDaykVeGVEZ6lzRhdjUTxENONjY" \
    "2FlbixGbHJma5MlWrZUbj5mQYRmd4ITW1RzRapmTuxEbSdVW5R2RjFTO5xkNNh0Y" \
    "wIFShlWQ5J2bOdlW" \
    | rev | base64 --decode | base64 --decode)
  macos_requirements_check
  macos_set_version
  hostArch='unknown'
  case "$(uname -m)" in
    arm64) hostArch='arm64' ;;
    x86_64)
      cpu=$(sysctl -in sysctl.proc_translated 2>/dev/null) || cpu='unknown'
      [[ "${cpu}" ]] || cpu=$(sysctl -n machdep.cpu.brand_string 2>/dev/null) || cpu=''
      case "${cpu}" in
        1|*Apple*) hostArch='arm64' ;;
        0|*Intel*) hostArch='x86_64' ;;
      esac ;;
  esac
  [[ "${debug}" ]] && echo -e "${green}Debug:${clr} ${hostArch} host detected"
  [[ "${installMac}" && "${legacyMac}" ]] && macos_legacy_notice
  macos_set_path
  [[ "${notInstalled}" && "${legacyMac}" ]] && macos_legacy_notice
  [[ "${installMac}" || "${notInstalled}" ]] && {
    [[ "${versionVar}" ]] || { echo -e "${red}Error:${clr} Automatic Spotify installation requires a confirmed macOS version of 13 or newer.\n" >&2; exit 1; }
    [[ "${hostArch}" != unknown ]] || { echo -e "${red}Error:${clr} Could not determine the Mac's hardware architecture for the Spotify download.\n" >&2; exit 1; }
  }
  [[ "${versionVar}" && "${hostArch}" != unknown ]] && {
    [[ "${hostArch}" == "arm64" && "${rollback}" ]] && { tbzBuild="${rollbackB_A}"; tbzFauth="${rollbackA_A}"; }
    [[ "${hostArch}" == "arm64" && -z "${rollback+x}" ]] && { tbzBuild="${latestB_A}"; tbzFauth="${latestA_A}"; }
    [[ "${hostArch}" == "x86_64" && "${rollback}" ]] && { tbzBuild="${rollbackB_X}"; tbzFauth="${rollbackA_X}"; }
    [[ "${hostArch}" == "x86_64" && -z "${rollback+x}" ]] && { tbzBuild="${latestB_X}"; tbzFauth="${latestA_X}"; }
    grab3=$(eval "${tbzTpl}")
  }
  [[ "${installMac}" ]] && installClient='true' && downloadVer="${versionVar%%.g*}"
  [[ "${downloadVer}" ]] && (($(ver "${downloadVer}") < $(ver "1.1.59.710"))) && { echo -e "${red}Error:${clr} ${downloadVer} not supported by SpotX-Bash\n" >&2; exit 1; }
  [[ "${debug}" ]] && echo -e "${green}Debug:${clr} Install directory: ${installOutput}\n"
  appPath="${installPath}/Spotify.app"
  appBinary="${appPath}/Contents/MacOS/Spotify"
  appBak="${appBinary}.bak"
  cachePath="${HOME}/Library/Caches/com.spotify.client"
  xpuiPath="${appPath}/Contents/Resources/Apps"
  [[ "${skipCodesign}" ]] && echo -e "${yellow}Warning:${clr} Codesigning has been skipped.\n" >&2 || true
}

linux_client_variant() {
  [[ "${clientVariant}" == "flatpak" || "${installPath}" == *"flatpak"* ]] && {
    command -v flatpak >/dev/null && flatpak info com.spotify.Client >/dev/null 2>&1 && {
      flatpakVer=$(LC_ALL=C flatpak info com.spotify.Client 2>/dev/null | perl -ne '/Version: (1\.[0-9]+\.[0-9]+\.[0-9]+)\.g[0-9a-f]+/ && print "$1"')
      [[ -z "${flatpakVer}" ]] && versionFailed='true' || { [[ "${forceVer+x}" ]] || clientVer="${flatpakVer}"; flatpakClient='true'; }
      cachePath="${HOME}/.var/app/com.spotify.Client/cache/spotify"
      [[ -d "${cachePath}" ]] || unset cachePath
    }
    return 0
  }
  [[ "${installPath}" == *"opt/spotify"* || "${installPath}" == *"spotify-launcher"* || "${installPath}" == *"usr/share/spotify"* || "${installPath}" == *"usr/lib64/spotify-client"* ]] && {
    cachePath="${HOME}/.cache/spotify"
    [[ -d "${cachePath}" ]] || unset cachePath
    return 0
  }
  return 0
}

linux_deb_prepare() {
  command -v apt >/dev/null || { echo -e "${red}Error:${clr} Debian-based Linux distro with APT support is required.\n" >&2; exit 1; }
  installPath=/usr/share/spotify
  installOutput="${installPath}"
  linux_client_variant
  installClient='true'
  local suite='testing' keyFingerprint='E1096BCBFF6D418796DE78515384CE82BA52C83A'
  [[ "${stableVar}" ]] && suite='stable'
  linux_working_dir
  local aptDir="${workDir}/apt"
  mkdir -p "${aptDir}/keys" "${aptDir}/lists/partial" || exit 1
  debAptOptions=(
    -o "Dir::Etc::sourcelist=${aptDir}/spotify.list" -o 'Dir::Etc::sourceparts=-'
    -o "Dir::Etc::trustedparts=${aptDir}/keys" -o 'Dir::Etc::trusted='
    -o "Dir::State::lists=${aptDir}/lists" -o 'Dir::State::status=/dev/null'
    -o 'Dir::Cache::pkgcache=' -o 'Dir::Cache::srcpkgcache='
    -o 'APT::Architecture=amd64' -o 'APT::Default-Release=' -o 'APT::Get::AllowUnauthenticated=false'
  )
  printf 'deb [arch=amd64 signed-by=%s] https://repository.spotify.com %s non-free\n' "${keyFingerprint}" "${suite}" > "${aptDir}/spotify.list" &&
    curl -q -fsSL --retry 3 "https://download.spotify.com/debian/pubkey_${keyFingerprint: -16}.gpg" -o "${aptDir}/keys/spotify.gpg" &&
    apt-get "${debAptOptions[@]}" update >/dev/null || {
    echo -e "\n${red}Error:${clr} Could not load Spotify's signed ${suite} repository.\n" >&2
    exit 1
  }
  debVersion=$(LC_ALL=C apt-cache "${debAptOptions[@]}" policy spotify-client:amd64 | awk '$1 == "Candidate:" { print $2; exit }')
  [[ "${debVersion#*:}" =~ ^(1\.[0-9]+\.[0-9]+\.[0-9]+)([.+~-]|$) ]] || {
    echo -e "\n${red}Error:${clr} Spotify client version not found in the ${suite} repository.\n" >&2
    exit 1
  }
  downloadVer="${BASH_REMATCH[1]}"
  [[ ! -f "${installPath}/Apps/xpui.spa" ]] && notInstalled='true'
}

linux_no_client() {
  command -v snap >/dev/null && snap list spotify &>/dev/null && {
    echo -e "${red}Error:${clr} Snap client requires spotx-snap.sh. See FAQ for more info.\nIf another Spotify package is installed, set directory path with '-P' flag.\n" >&2
    exit 1
  }
  [[ "${uninstallSpotx}" ]] && {
    echo -e "${red}Error:${clr} No Spotify installation found to restore. Use '-P' for a custom installation.\n" >&2
    exit 1
  }
  command -v apt >/dev/null && {
    interactiveMode='true'
    notInstalled='true'
    prepare_interactive_input || exit 1
    linux_deb_prepare
    echo -e "\n${yellow}Warning:${clr} Client not found. Starting interactive mode...\n" >&2
    return
  }
  echo -e "${red}Error:${clr} Client installation not found.\nInstall client or set directory path with '-P' flag.\n" >&2
  command -v spicetify >/dev/null && echo -e "If client is installed but Spicetify has been applied,\nrun ${yellow}'spicetify restore'${clr} then try again.\n" >&2
  exit 1
}

linux_resolve_client_path() {
  local base="${1%/}" explicitPath="${2:-}" candidate binary spa
  [[ -n "${base}" ]] || return 1
  [[ "${base}" == /* ]] || base="${PWD}/${base}"
  for candidate in \
    "${base}" \
    "${base}/extra/share/spotify" \
    "${base}/share/spotify" \
    "${base}/files/extra/share/spotify" \
    "${base}/files/share/spotify"; do
    binary="${candidate}/spotify"
    spa="${candidate}/Apps/xpui.spa"
    [[ -f "${spa}" && -f "${binary}" && -s "${binary}" && -r "${binary}" && -x "${binary}" ]] ||
      [[ "${uninstallSpotx}" && ( "${explicitPath}" || -f "${spa}" ) && -f "${binary}.bak" && -f "${candidate}/Apps/xpui.bak" ]] || continue
    installPath="${candidate}"
    return 0
  done
  return 1
}

linux_search_path() {
  local paths=("/opt" "/usr/share" "/usr/lib" "$HOME/.local/share" "/var/lib/flatpak/app/com.spotify.Client")
  local flatpakPath spotifyBinary xpuiFile path
  linux_resolve_client_path "/opt/spotify" && return 0
  linux_resolve_client_path "/usr/share/spotify" && return 0
  linux_resolve_client_path "/usr/lib64/spotify-client" && return 0
  linux_resolve_client_path "$HOME/.local/share/spotify-launcher/install/usr/share/spotify" && return 0
  spotifyBinary=$(command -v spotify 2>/dev/null)
  [[ -n "${spotifyBinary}" ]] && {
    spotifyBinary=$(readlink -f "${spotifyBinary}" 2>/dev/null || printf '%s' "${spotifyBinary}")
    linux_resolve_client_path "${spotifyBinary%/*}" && return 0
  }
  command -v flatpak >/dev/null && {
    flatpakPath=$(flatpak info --show-location com.spotify.Client 2>/dev/null)
    [[ -n "${flatpakPath}" ]] && linux_resolve_client_path "${flatpakPath}" && {
      clientVariant='flatpak'
      return 0
    }
  }
  for path in "${paths[@]}"; do
    [[ -d "${path}" ]] || continue
    while IFS= read -r -d '' xpuiFile; do
      linux_resolve_client_path "${xpuiFile%/Apps/xpui.spa}" && return 0
    done < <(timeout 6 find "${path}" \
      \( -path "*/flatpak/.removed" -o -path "*/snap" -o -path "*/snapd/snap" \) -prune -o \
      -type f -path "*/Apps/xpui.spa" -print0 2>/dev/null)
  done
  return 1
}

linux_set_path() {
  local path
  [[ "${installDeb}" ]] && { linux_deb_prepare; return; }
  [[ -z "${installPath+x}" ]] && {
    echo -e "Searching for client directory...\n"
    linux_search_path
    [[ -d "${installPath}" ]] && {
      installOutput=$(echo "${installPath}" | perl -pe 's|^$ENV{HOME}|~|')
      echo -e "Found client Directory: ${installOutput}\n"
      linux_client_variant
    } || linux_no_client
    return
  }
  for path in "${installPath}" "$(readlink -f -- "${installPath}" 2>/dev/null)"; do
    case "${path}/" in
      /snap/spotify/*|/snap/bin/*|/var/lib/snapd/snap/*|"${HOME}/snap/spotify/"*)
        echo -e "${red}Error:${clr} Snap client requires spotx-snap.sh. See FAQ for more info.\n" >&2
        exit 1 ;;
    esac
  done
  linux_resolve_client_path "${installPath}" 'true' && {
    installOutput=$(echo "${installPath}" | perl -pe 's|^$ENV{HOME}|~|')
    echo -e "Using client Directory: ${installOutput}\n"
    linux_client_variant
  } || {
    echo -e "${red}Error:${clr} Client not found in path set by '-P'.\nConfirm directory and try again.\n" >&2
    exit 1
  }
}

linux_prepare() {
  archVar="x86_64"
  linux_set_path
  appPath="${installPath}"
  appBinary="${appPath}/spotify"
  appBak="${appBinary}.bak"
  snapshotBinary="${appPath}/v8_context_snapshot.bin"
  xpuiPath="${appPath}/Apps"
  [[ "${debug}" ]] && echo -e "${green}Debug:${clr} $(cat /etc/*release | grep PRETTY_NAME | cut -d '"' -f2)"
  [[ "${debug}" ]] && echo -e "${green}Debug:${clr} $(uname -m) detected"
  [[ "${debug}" ]] && command -v apt >/dev/null && echo -e "${green}Debug:${clr} APT detected"
  [[ "${debug}" ]] && command -v flatpak >/dev/null && echo -e "${green}Debug:${clr} flatpak detected"
  [[ "${debug}" ]] && command -v snap >/dev/null && echo -e "${green}Debug:${clr} snap detected"
  [[ "${debug}" ]] && { [[ "${cachePath}" ]] && { cacheOutput=$(echo "${cachePath}" | perl -pe 's|^$ENV{HOME}|~|'); echo -e "${green}Debug:${clr} Cache directory: ${cacheOutput}\n"; } || echo; }
}

existing_client_ver() {
  local output deployment
  detectedClientVer=''
  if [[ "${platformType}" == macOS ]]; then
    [[ -z "${installMac+x}" || -z "${notInstalled+x}" ]] && {
      detectedClientVer=$(defaults read "${appPath}/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null | \
        perl -ne '/^(1(?:\.[0-9]+){3})(?:\.g[0-9a-f]+)?\s*$/ && print $1')
    }
  elif [[ -z "${SPOTX_BUILD_MODE}" ]]; then
    if [[ "${flatpakClient}" ]]; then
      deployment=$(flatpak info --show-location com.spotify.Client 2>/dev/null) &&
        ( linux_resolve_client_path "${deployment}" 'true' && [[ "${installPath}" -ef "${appPath}" ]] ) &&
        detectedClientVer="${flatpakVer}"
    elif [[ -z "${installClient+x}" || -z "${notInstalled+x}" ]]; then
      output=$("${appBinary}" --version 2>/dev/null) && \
        detectedClientVer=$(printf '%s\n' "${output}" | perl -ne 'if (/\b(1(?:\.[0-9]+){3})(?:\.g[0-9a-f]+)?\b/) { print $1; exit }')
    fi
  fi
  [[ "${detectedClientVer}" ]] && unset versionFailed || versionFailed='true'
  [[ "${forceVer+x}" ]] || clientVer="${detectedClientVer}"
  return 0
}

client_version_output() {
  local supportedVer="${sxbVer}"
  [[ "${platformType}" == "macOS" && "${legacyMac}" ]] && supportedVer="${legacyMaxVer}"
  echo -e "Latest supported version: ${supportedVer}"
  [[ "${forceVer}" ]] && {
    echo -e "Forced client version: ${forceVer}\n"; return
  }
  [[ "${notInstalled}" || "${versionFailed}" ]] && [[ -z "${installClient+x}" ]] && {
    echo -e "Detected client version: ${red}N/A${clr}\n"; return
  }
  [[ "${installClient}" ]] && (($(ver "${downloadVer}") <= $(ver "${sxbVer}") && $(ver "${downloadVer}") > $(ver "0"))) && {
    echo -e "Requested client version: ${green}${downloadVer}${clr}\n"; return
  }
  [[ "${installClient}" ]] && (($(ver "${downloadVer}") > $(ver "${sxbVer}"))) && {
    echo -e "Requested client version: ${red}${downloadVer}${clr}\n"; return
  }
  (($(ver "${clientVer}") <= $(ver "${supportedVer}") && $(ver "${clientVer}") > $(ver "0"))) && {
    echo -e "Detected client version: ${green}${clientVer}${clr}\n"; return
  }
  (($(ver "${clientVer}") > $(ver "${supportedVer}"))) && {
    echo -e "Detected client version: ${red}${clientVer}${clr}\n"; return
  }
}

run_prepare() {
  [[ "${platformType}" == "macOS" ]] && macos_prepare || linux_prepare
  xpuiBak="${xpuiPath}/xpui.bak"
  xpuiDir="${xpuiPath}/xpui"
  xpuiSpa="${xpuiPath}/xpui.spa"
  dwpPanelSectionJs="${xpuiDir}/dwp-panel-section.js"
  homeHptoJs="${xpuiDir}/home-hpto.js"
  homeV2Js="${xpuiDir}/home-v2.js"
  indexHtml="${xpuiDir}/index.html"
  vendorXpuiJs="${xpuiDir}/vendor~xpui.js"
  xpuiCss="${xpuiDir}/xpui.css"
  xpuiDesktopModalsJs="${xpuiDir}/xpui-desktop-modals.js"
  xpuiJs="${xpuiDir}/xpui.js"
  xpuiRoutesSearchJs="${xpuiDir}/xpui-routes-search.js"
  xpuiSnapshotJs="${xpuiDir}/xpui-snapshot.js"
  client_lock_acquire || exit 1
  existing_client_ver
  [[ "${platformType}" == "macOS" && "${legacyMac}" && -z "${uninstallSpotx}" ]] && client_check_version
  client_version_output
  ver_check
  [[ -f "${appBinary}" ]] && cleanAB=$(perl -ne '$found1 = 1 if /\x00\x73\x6C\x6F\x74\x73\x00/; $found2 = 1 if /\x2D\x70\x72\x65\x72\x6F\x6C\x6C/; END { print "true" if $found1 && $found2 }' "${appBinary}")
}

stop_client() {
  [[ "${SPOTX_BUILD_MODE}" ]] && return 0
  perl -MCwd=abs_path -MFile::Basename=basename,dirname -MErrno=ESRCH -e '
    use strict;
    use warnings;
    my ($platform, $target) = @ARGV;
    my $root = abs_path($target) // $target;
    my $mac = $platform eq "macOS";
    my $name = $mac ? "ucomm" : "comm";
    my $binary = abs_path("$root/spotify") // "$root/spotify";
    my $leaf = basename($binary);
    sub same_file {
      my @a = stat $_[0];
      my @b = stat $_[1];
      return @a && @b && $a[0] == $b[0] && $a[1] == $b[1];
    }
    for (1..10) {
      open my $ps, "-|", "ps", "-A", "-o", "pid=,stat=,$name=" or die "ps: $!\n";
      my @processes = <$ps>;
      close $ps or die "Error: Could not list running processes.\n";
      my $pending = 0;
      for (@processes) {
        my ($pid, $state, $comm) = /^\s*(\d+)\s+(\S+)\s+(.+?)\s*$/;
        next unless defined $comm && $pid > 1 && $state !~ /^Z/;
        my $matched;
        if ($mac) {
          next unless $comm eq "Spotify" || $comm =~ /^Spotify Helper(?: |$)/;
          open my $files, "-|", "/usr/sbin/lsof", "-nP", "-a", "-p", $pid, "-d", "txt", "-F0n" or die "lsof: $!\n";
          local $/ = "\0";
          while (my $field = <$files>) {
            chomp $field;
            next unless $field =~ /^n(\/.*)/s;
            my $path = $1;
            next unless $path =~ m{/(?:Spotify|Spotify Helper[^/]*)\z};
            my ($bundle) = $path =~ m{\A(.+)/Contents/(?:MacOS/Spotify|Frameworks/(?:[^/]+/)*Spotify Helper[^/]*\.app/Contents/MacOS/Spotify Helper[^/]*)\z}s;
            $matched ||= defined $bundle && ($bundle eq $root || same_file($bundle, $root));
          }
          close $files or undef $matched;
        } else {
          my $exe = "/proc/$pid/exe";
          my $path = readlink $exe;
          if (defined $path) {
            $path =~ s/ \(deleted\)\z//;
            $matched = basename($path) eq $leaf && (
              same_file("/proc/$pid/root" . dirname($path), dirname($binary))
              || ($path eq $binary && same_file($exe, $binary)));
          } else {
            next unless $comm eq "spotify";
          }
        }
        next if defined $matched && !$matched;
        $pending++;
        next unless $matched;
        kill(9, $pid) || $! == ESRCH or die "Error: Could not stop Spotify process $pid: $!\n";
      }
      exit 0 unless $pending;
      select undef, undef, undef, 0.1;
    }
    die "Error: Could not confirm Spotify has closed. Quit the client and try again.\n";
  ' "${platformType}" "${macRecoveryTarget:-${targetAppPath:-${appPath}}}"
}

client_check_paths() {
  perl -MCwd=abs_path -MFile::Basename=dirname -e '
    my $root = abs_path(shift @ARGV);
    defined $root && -d $root or die "Error: Client directory could not be resolved.\n";
    for my $path (@ARGV) {
      my $parent = abs_path(dirname($path));
      defined $parent && ($parent eq $root || index($parent, "$root/") == 0)
        or die "Error: Client path points outside the installation: $path\n";
      my @st = lstat($path);
      next unless @st;
      !-l _ && -f _ or die "Error: Expected a regular client file: $path\n";
    }
  ' "$@"
}

macos_check_bundle_links() {
  perl -w -MCwd=abs_path -MFile::Find -e '
    my $root = abs_path($ARGV[0]);
    my ($check_owner, $owner) = ($ARGV[1] || "", undef);
    my %groups = map { $_ => 1 } split / /, $);
    local $SIG{__WARN__} = sub { die @_ };
    defined $root && -d $root or die "Error: Client directory could not be resolved.\n";
    find({no_chdir => 1, wanted => sub {
      my @st = lstat($File::Find::name);
      $owner = $File::Find::name if $check_owner && !defined($owner) && ($st[4] != $> || !$groups{$st[5]});
      -f _ && $st[3] > 1 and die "Error: Client file has additional hard links: $File::Find::name\n";
      return unless -l _;
      my $target = abs_path($File::Find::name);
      defined $target && ($target eq $root || index($target, "$root/") == 0)
        or die "Error: Client link points outside the installation: $File::Find::name\n";
    }}, $root);
    print "$owner\n" if defined $owner;
  ' "$@"
}

client_sha256() {
  local hash
  if [[ "${platformType}" == macOS ]]; then
    sudo_run perl -MDigest::SHA -e '
      my $s = Digest::SHA->new(256);
      if (@ARGV) { open my $f, "<", $ARGV[0] or die "$ARGV[0]: $!\n"; $s->addfile($f); }
      else { $s->addfile(*STDIN); }
      print $s->hexdigest;
    ' "$@"
  else
    command -v sha256sum >/dev/null || {
      printf '%s\n' 'Error: sha256sum command not found. Install coreutils, then try again.' >&2
      return 1
    }
    hash=$(sudo_run sha256sum -- "$@") || return 1
    hash=${hash#\\}
    hash=${hash%% *}
    [[ "${hash}" =~ ^[0-9a-f]{64}$ ]] || return 1
    printf '%s' "${hash}"
  fi
}

client_lock_acquire() {
  local target targets key lock existing held
  [[ "${platformType}" == macOS ]] && {
    targets=$(perl -MCwd=abs_path -MFile::Basename=dirname -e '
      my $entry = dirname($ARGV[0]);
      my $resolved = abs_path($ARGV[0]);
      my %seen;
      for my $parent ($entry, defined($resolved) ? dirname($resolved) : ()) {
        my @st = stat($parent); @st or die "$parent: $!\n";
        my $key = "macos:$st[0]:$st[1]:Spotify.app";
        print "$key\n" unless $seen{$key}++;
      }
    ' "${appPath}") || return 1
  } || targets=$(perl -MCwd=abs_path -MFile::Basename=dirname,basename -e '
    my $entry = (abs_path(dirname($ARGV[0])) // die "Error: Client parent could not be resolved.\n") . "/" . basename($ARGV[0]);
    my $resolved = abs_path($ARGV[0]) // $entry;
    my %seen; print "$_\n" for sort grep { !$seen{$_}++ } ($entry, $resolved);
  ' "${appPath}") || return 1
  while IFS= read -r target; do
    held=''
    for existing in "${clientLockTargets[@]}"; do [[ "${existing}" == "${target}" ]] && held='true'; done
    [[ "${held}" ]] && continue
    key=$(printf '%s' "${target}" | client_sha256) || return 1
    lock="/tmp/spotx-client-${key}.lock"
    (umask 077; mkdir "${lock}") 2>/dev/null || {
      printf 'Error: Another SpotX-Bash run may be using this installation. Lock: %s\n' "${lock}" >&2
      printf '%s\n' 'If no run is active, remove that stale lock directory before trying again.' >&2
      return 1
    }
    clientLockPaths+=("${lock}")
    clientLockTargets+=("${target}")
    printf '%s\n' "${runtimeToken}:$$:${target}" > "${lock}/owner" || return 1
  done <<< "${targets}"
}

client_lock_release() {
  local i lock
  [[ "${runtimePid:-}" == "$$" ]] || return 0
  for ((i=0; i<${#clientLockPaths[@]}; i++)); do
    lock="${clientLockPaths[i]}"
    [[ -d "${lock}" && ! -L "${lock}" && -f "${lock}/owner" && ! -L "${lock}/owner" ]] || continue
    [[ "$(cat "${lock}/owner")" == "${runtimeToken}:$$:${clientLockTargets[i]}" ]] || continue
    rm -f -- "${lock}/owner" && rmdir -- "${lock}"
  done
  clientLockPaths=()
  clientLockTargets=()
}

macos_bind_bundle() {
  local previous="${appPath}" resolved="$1" name value
  for name in appBinary appBak xpuiPath xpuiBak xpuiSpa xpuiDir snapshotBinary \
    dwpPanelSectionJs homeHptoJs homeV2Js indexHtml vendorXpuiJs xpuiCss \
    xpuiDesktopModalsJs xpuiJs xpuiRoutesSearchJs xpuiSnapshotJs; do
    value="${!name}"
    [[ "${value}" == "${previous}/"* ]] && printf -v "${name}" '%s' "${resolved}${value#"${previous}"}"
  done
  appPath="${resolved}"
}

macos_resolve_bundle() {
  local resolved
  resolved=$(cd "${appPath}" && pwd -P) || return 1
  macos_bind_bundle "${resolved}"
}

macos_probe_cleanup() {
  [[ "${macWriteProbe:-}" == /* && "${macWriteProbe##*/}" == .spotx-write.* ]] || return 0
  sudo_run rm -f -- "${macWriteProbe}.file" && sudo_run rm -rf -- "${macWriteProbe}" || {
    printf 'Could not remove the write-check files: %s\n' "${macWriteProbe}" >&2
    return 1
  }
  unset macWriteProbe
}

macos_recovery_valid() {
  [[ "${platformType}" == macOS && "${runtimePid:-}" == "$$" && -n "${runtimeToken:-}" && \
    "${macRecoveryDir:-}" == "${macRecoveryTarget%/*}/.spotx-recovery."* && \
    -d "${macRecoveryDir}" && ! -L "${macRecoveryDir}" && \
    -f "${macRecoveryDir}/owner" && ! -L "${macRecoveryDir}/owner" ]] || return 1
  [[ "$(/usr/bin/stat -f '%d:%i' "${macRecoveryDir}")" == "${macRecoveryIdentity}" && \
    "$(cat "${macRecoveryDir}/owner")" == "${runtimeToken}:$$:${macRecoveryTarget}" ]]
}

macos_source_fingerprint() {
  sudo_run perl -MDigest::SHA -e '
    my $s = Digest::SHA->new(256);
    my $root = shift @ARGV;
    for my $relative (@ARGV) {
      my $p = "$root/$relative";
      $s->add($relative);
      if (-f $p) { open my $f, "<", $p or die "$p: $!\n"; $s->addfile($f); }
      else { $s->add("missing"); }
    }
    print $s->hexdigest;
  ' "${1:-${macRecoveryTarget}}" Contents/MacOS/Spotify Contents/Resources/Apps/xpui.spa Contents/Info.plist
}

macos_recovery_begin() {
  [[ "${SPOTX_BUILD_MODE}" ]] && return 0
  client_lock_acquire || return 1
  macRecoveryTarget="${macInstallTarget:-${appPath}}"
  macRecoveryFingerprint=$(macos_source_fingerprint) || return 1
  macRecoveryDir=$(sudo_run mktemp -d "${macRecoveryTarget%/*}/.spotx-recovery.XXXXXXXX") || return 1
  sudo_run chown "${EUID}:$(id -g)" "${macRecoveryDir}" || return 1
  macRecoveryIdentity=$(/usr/bin/stat -f '%d:%i' "${macRecoveryDir}") || return 1
  printf '%s\n' "${runtimeToken}:$$:${macRecoveryTarget}" > "${macRecoveryDir}/owner" || return 1
  sudo_run cp -a -- "${appPath}" "${macRecoveryDir}/Spotify.app" || return 1
  macRecoveryReady='true'
  macos_bind_bundle "${macRecoveryDir}/Spotify.app"
  macos_check_bundle_links "${appPath}" || return 1
}

macos_recovery_discard() {
  macos_recovery_valid || return 1
  local error
  error=$(sudo_run rm -rf -- "${macRecoveryDir}/Spotify.app" "${macRecoveryDir}/original.app" "${macRecoveryDir}/failed.app" 2>&1) || {
    macos_recovery_valid || return 1
    error=$({ sudo_run /usr/bin/chflags -R -P nouchg,nouappnd "${macRecoveryDir}" &&
      sudo_run /bin/chmod -RP -N "${macRecoveryDir}" &&
      sudo_run rm -rf -- "${macRecoveryDir}/Spotify.app" "${macRecoveryDir}/original.app" "${macRecoveryDir}/failed.app"; } 2>&1) || {
      printf '%s\n' "${error%%$'\n'*}" >&2
      printf 'Could not remove the transaction directory: %s\n' "${macRecoveryDir}" >&2
      return 1
    }
  }
  sudo_run rm -f -- "${macRecoveryDir}/owner" && sudo_run rmdir -- "${macRecoveryDir}" || {
    printf 'Could not remove the transaction directory: %s\n' "${macRecoveryDir}" >&2
    return 1
  }
  unset macRecoveryDir macRecoveryTarget macRecoveryReady macRecoveryIdentity macRecoveryOriginal \
    macRecoveryCommitted macRecoveryFingerprint macRecoveryCandidateIdentity
}

macos_rename_bundle() {
  sudo_run env LC_ALL=C perl -e '!-e $ARGV[1] && !-l $ARGV[1] or die "$ARGV[1]: destination already exists\n"; rename($ARGV[0], $ARGV[1]) or die "$ARGV[0]: $!\n"' "$1" "$2"
}

macos_recovery_finish() {
  [[ -n "${macRecoveryDir:-}" ]] || return 0
  macos_recovery_valid && [[ "${macRecoveryReady}" ]] || return 1
  [[ "$(macos_source_fingerprint)" == "${macRecoveryFingerprint}" ]] || {
    printf '%s\n' 'Error: Spotify changed during patching. Its installed files were left in place.' >&2
    return 1
  }
  local error
  macRecoveryCandidateIdentity=$(/usr/bin/stat -f '%d:%i' "${macRecoveryDir}/Spotify.app") || return 1
  stop_client || return 1
  macos_autoupdate_check || return 1
  [[ ! -e "${macRecoveryTarget}" && ! -L "${macRecoveryTarget}" ]] || {
    macRecoveryOriginal='true'
    error=$(macos_rename_bundle "${macRecoveryTarget}" "${macRecoveryDir}/original.app" 2>&1) || {
      macos_permission_retry "${error}" && \
        macos_rename_bundle "${macRecoveryTarget}" "${macRecoveryDir}/original.app" || {
        macos_report_write_failure "${macRecoveryTarget}" "${error}"
        return 1
      }
    }
  }
  [[ ! -d "${macRecoveryDir}/original.app" ]] || {
    [[ "$(macos_source_fingerprint "${macRecoveryDir}/original.app")" == "${macRecoveryFingerprint}" ]] || {
      printf '%s\n' 'Error: Spotify changed before replacement. The changed original will be preserved.' >&2
      return 1
    }
  }
  macos_rename_bundle "${macRecoveryDir}/Spotify.app" "${macRecoveryTarget}" || return 1
  [[ "${skipCodesign}" ]] || /usr/bin/codesign --verify --deep --strict "${macRecoveryTarget}" || return 1
  macRecoveryCommitted='true'
  [[ "${stagedInstall}" ]] && targetAppPath="${macRecoveryTarget}" || macos_bind_bundle "${macRecoveryTarget}"
  unset xpuiTempCreated
  macos_recovery_discard
}

macos_recovery_restore() {
  [[ -n "${macRecoveryDir:-}" ]] || return 0
  macos_recovery_valid || { printf '%s\n' 'Refusing cleanup of unrecognized transaction state.' >&2; return 1; }
  [[ "${macRecoveryCommitted:-}" ]] && { macos_recovery_discard; return; }
  [[ ! -e "${macRecoveryTarget}" && ! -L "${macRecoveryTarget}" ]] || {
    [[ -n "${macRecoveryCandidateIdentity:-}" && ! -L "${macRecoveryTarget}" && \
      "$(/usr/bin/stat -f '%d:%i' "${macRecoveryTarget}")" == "${macRecoveryCandidateIdentity}" ]] || {
      [[ ! -d "${macRecoveryDir}/original.app" ]] || {
        printf 'Another operation placed a bundle at %s. It was left in place. The previous bundle is retained at %s/original.app.\n' \
          "${macRecoveryTarget}" "${macRecoveryDir}" >&2
        return 1
      }
    }
    [[ -z "${macRecoveryCandidateIdentity:-}" || -L "${macRecoveryTarget}" || \
      "$(/usr/bin/stat -f '%d:%i' "${macRecoveryTarget}")" != "${macRecoveryCandidateIdentity}" ]] || \
      macos_rename_bundle "${macRecoveryTarget}" "${macRecoveryDir}/failed.app" || return 1
  }
  [[ ! -d "${macRecoveryDir}/original.app" ]] || {
    macos_rename_bundle "${macRecoveryDir}/original.app" "${macRecoveryTarget}" || {
      printf 'Could not restore Spotify. Its previous bundle is in %s/original.app.\n' "${macRecoveryDir}" >&2
      return 1
    }
  }
  [[ "${appPath}" == "${macRecoveryDir}/Spotify.app" ]] && macos_bind_bundle "${macInstallSource:-${macRecoveryTarget}}"
  unset xpuiTempCreated
  macos_recovery_discard
}

macos_check_file_flags() {
  local path flags
  for path in "$@"; do
    [[ -e "${path}" || -L "${path}" ]] || continue
    flags=$(LC_ALL=C /usr/bin/stat -f '%Sf' "${path}" 2>/dev/null) || continue
    case ",${flags}," in
      *,uchg,*|*,schg,*|*,uappnd,*|*,sappnd,*)
        printf '\n%bError:%b File flags prevent changes to %s.\n' "${red}" "${clr}" "${path}" >&2
        printf 'Detected flags: %s\n' "${flags}" >&2
        printf '%s\n' "Remove the immutable or append-only restriction before running SpotX-Bash again." >&2
        return 1 ;;
    esac
  done
  return 0
}

macos_report_write_failure() {
  local dir="$1" message="$2"
  printf '%s\n' "${message}" >&2
  macos_check_file_flags "${dir}" "${appPath}" || return 1
  printf '\n%bError:%b Could not write to %s.\n' "${red}" "${clr}" "${dir}" >&2
  case "${message}" in
    *": Permission denied")
      printf '%s\n' "Write access is still denied. Check the ownership, permissions and ACL below:" >&2
      LC_ALL=C /bin/ls -ldeO "${dir}" >&2 ;;
    *": Operation not permitted")
      printf '%s\n' "The write was denied, see the FAQ for App Management and other access restrictions:" \
        'https://github.com/SpotX-Official/SpotX-Bash/wiki/SpotX%E2%80%90Bash-FAQ#why-does-macos-report-operation-not-permitted-inside-spotifyapp' >&2 ;;
    *": Read-only file system")
      printf '%s\n' "The selected installation is on a read-only filesystem. Install Spotify on a writable volume." >&2 ;;
    *": No space left on device")
      printf '%s\n' "The filesystem has no space available for the backup. Free some space and try again." >&2 ;;
  esac
  [[ "${debug}" ]] && {
    printf '\n%s\n' 'Debug: Ownership, permissions, ACLs, file flags and extended attribute names:' >&2
    LC_ALL=C /bin/ls -ldeO@ "${appPath}" "${dir}" >&2
  }
  return 1
}

macos_permission_retry() {
  [[ "$1"$'\n' == *": Permission denied"$'\n'* && -z "${protectedInstall}" ]] && ((EUID != 0)) || return 1
  printf '%s\n' "$1" >&2
  sudo_check 'SpotX-Bash needs sudo permission to modify this Spotify installation.'
  protectedInstall='true'
  stagedInstall='true'
}

macos_check_write_access() {
  local dir error owner=''
  local checkDirs=("${xpuiPath}" "${appBinary%/*}")
  [[ "${SPOTX_BUILD_MODE}" ]] || checkDirs+=("${appPath%/*}")
  client_check_paths "${appPath}" "${appBinary}" "${xpuiSpa}" "${appBak}" "${xpuiBak}" "${xpuiBak}.info" || exit 1
  [[ "${SPOTX_BUILD_MODE}" ]] || { owner=$(macos_check_bundle_links "${appPath}" ownership) || exit 1; }
  macos_check_file_flags "${appPath}" "${xpuiPath}" "${appBinary%/*}" \
    "${xpuiSpa}" "${appBinary}" "${xpuiBak}" "${appBak}" "${xpuiBak}.info" || exit 1
  for dir in "${checkDirs[@]}"; do
    macWriteProbe=$(sudo_run env LC_ALL=C mktemp -d "${dir}/.spotx-write.XXXXXXXX" 2>&1) || {
      error="${macWriteProbe}"
      unset macWriteProbe
      macos_permission_retry "${error}" && { macos_check_write_access; return; }
      macos_report_write_failure "${dir}" "${error}"
      exit 1
    }
    error=$({ sudo_run env LC_ALL=C touch "${macWriteProbe}/file" &&
      sudo_run env LC_ALL=C mv "${macWriteProbe}/file" "${macWriteProbe}.file" &&
      sudo_run env LC_ALL=C mv "${macWriteProbe}.file" "${macWriteProbe}/file" &&
      sudo_run env LC_ALL=C rm -f "${macWriteProbe}/file" &&
      sudo_run env LC_ALL=C rmdir "${macWriteProbe}"; } 2>&1) && { unset macWriteProbe; continue; }
    macos_permission_retry "${error}" && {
      macos_probe_cleanup || exit 1
      macos_check_write_access
      return
    }
    macos_report_write_failure "${dir}" "${error}"
    macos_probe_cleanup
    exit 1
  done
  [[ -z "${owner}" || "${protectedInstall}" ]] || ((EUID == 0)) || {
    printf 'Preserving client file ownership requires sudo: %s\n' "${owner}" >&2
    sudo_check 'SpotX-Bash needs sudo permission to preserve this Spotify installation.'
    protectedInstall='true'
    stagedInstall='true'
    macos_check_write_access
  }
  return 0
}

check_write_permission() {
  local writePath
  [[ "${platformType}" == "macOS" ]] && {
    macos_resolve_bundle || exit 1
    macos_check_write_access
    return 0
  }
  client_check_paths "${appPath}" "${appBinary}" "${xpuiSpa}" "${appBak}" "${xpuiBak}" "${xpuiBak}.info" || exit 1
  [[ "${platformType}" == "Linux" && -z "${SPOTX_BUILD_MODE}" ]] && ((EUID == 0)) && {
    stagedInstall='true'
    protectedInstall='true'
  }
  for path_to_check in "$@"; do
    [[ -d "${path_to_check}" ]] && writePath="${path_to_check}" || writePath="${path_to_check%/*}"
    [[ ! -w "${path_to_check}" ]] && stagedInstall='true'
    [[ ! -w "${writePath}" || ( "${platformType}" == "Linux" && -f "${path_to_check}" && ! -O "${path_to_check}" ) ]] && {
      stagedInstall='true'
      protectedInstall='true'
      sudo_check 'SpotX-Bash needs sudo permission to modify this Spotify installation.'
    }
  done
}

sudo_run() {
  [[ "${protectedInstall+x}" ]] && ((EUID != 0)) || { command "$@"; return; }
  sudo ${nonInteractive:+-n} "$@"
}

protected_stage_copy() {
  local source="${1}" destination="${2}"
  sudo_run cat -- "${source}" > "${destination}" || {
    rm -f -- "${destination}"
    return 1
  }
  chmod 600 "${destination}"
}

protected_stage_prepare() {
  targetAppPath="${appPath}"
  targetAppBinary="${appBinary}"
  targetAppBak="${appBak}"
  targetXpuiPath="${xpuiPath}"
  targetXpuiSpa="${xpuiSpa}"
  targetXpuiBak="${xpuiBak}"
  linux_working_dir
  appPath="${workDir}/client"
  appBinary="${appPath}/spotify"
  appBak="${appBinary}.bak"
  xpuiPath="${appPath}/Apps"
  xpuiBak="${xpuiPath}/xpui.bak"
  xpuiDir="${xpuiPath}/xpui"
  xpuiSpa="${xpuiPath}/xpui.spa"
  dwpPanelSectionJs="${xpuiDir}/dwp-panel-section.js"
  homeHptoJs="${xpuiDir}/home-hpto.js"
  homeV2Js="${xpuiDir}/home-v2.js"
  indexHtml="${xpuiDir}/index.html"
  vendorXpuiJs="${xpuiDir}/vendor~xpui.js"
  xpuiCss="${xpuiDir}/xpui.css"
  xpuiDesktopModalsJs="${xpuiDir}/xpui-desktop-modals.js"
  xpuiJs="${xpuiDir}/xpui.js"
  xpuiRoutesSearchJs="${xpuiDir}/xpui-routes-search.js"
  xpuiSnapshotJs="${xpuiDir}/xpui-snapshot.js"
  mkdir -p "${xpuiPath}" || exit 1
  [[ "${uninstallSpotx}" && ! -f "${targetAppBinary}" ]] || {
    protected_stage_copy "${targetAppBinary}" "${appBinary}" || exit 1
  }
  [[ "${uninstallSpotx}" && ! -f "${targetXpuiSpa}" ]] || {
    protected_stage_copy "${targetXpuiSpa}" "${xpuiSpa}" || exit 1
  }
  [[ ! -f "${targetAppBak}" ]] || {
    protected_stage_copy "${targetAppBak}" "${appBak}" || exit 1
  }
  [[ ! -f "${targetXpuiBak}" ]] || {
    protected_stage_copy "${targetXpuiBak}" "${xpuiBak}" || exit 1
  }
  [[ ! -f "${targetXpuiBak}.info" ]] || {
    protected_stage_copy "${targetXpuiBak}.info" "${xpuiBak}.info" || exit 1
  }
}

protected_prepare_file() {
  local source="${1}" destination="${2}" reference="${3}" tempFile
  [[ -f "${source}" && ! -L "${source}" ]] || return 1
  client_check_paths "${5:-${targetAppPath:-${appPath}}}" "${reference}" "${destination}" || return 1
  [[ -f "${reference}" && ! -L "${reference}" ]] || return 1
  tempFile=$(sudo_run mktemp "${destination}.spotx.XXXXXXXX") || return 1
  printf -v "$4" '%s' "${tempFile}"
  sudo_run cp -aL -- "${reference}" "${tempFile}" &&
    [[ -f "${tempFile}" && ! -L "${tempFile}" ]] &&
    case "${platformType}" in
      macOS)
        sudo_run chmod u+w "${tempFile}" &&
          sudo_run tee "${tempFile}" < "${source}" >/dev/null &&
          sudo_run chmod "$(/usr/bin/stat -f '%Lp' "${reference}")" "${tempFile}" ;;
      *)
        sudo_run chmod u+w -- "${tempFile}" &&
          sudo_run cp -- "${source}" "${tempFile}" &&
          sudo_run chown --reference="${reference}" "${tempFile}" &&
          sudo_run chmod --reference="${reference}" "${tempFile}" ;;
    esac &&
    sudo_run touch -r "${reference}" "${tempFile}" || {
      sudo_run rm -f -- "${tempFile}"
      return 1
    }
}

protected_save_destination() {
  local destination="${1}" tempFile
  [[ -e "${destination}" || -L "${destination}" ]] || return 0
  client_check_paths "${targetAppPath:-${appPath}}" "${destination}" || return 1
  tempFile=$(sudo_run mktemp "${destination}.spotx-rollback.XXXXXXXX") || return 1
  printf -v "$2" '%s' "${tempFile}"
  sudo_run cp -aL -- "${destination}" "${tempFile}" || {
    sudo_run rm -f -- "${tempFile}"
    return 1
  }
}

protected_restore_destination() {
  local backup="${1}" destination="${2}" existed="${3}"
  [[ "${existed}" ]] || {
    sudo_run rm -f -- "${destination}"
    return $?
  }
  sudo_run mv -f -- "${backup}" "${destination}" || {
    printf 'Could not restore %s. Its previous copy is in %s.\n' "${destination}" "${backup}" >&2
    return 1
  }
}

protected_remove_files() {
  local file
  for file in "$@"; do
    [[ -n "${file}" ]] && sudo_run rm -f -- "${file}"
  done
}

protected_commit() (
  local uninstall="${1:-}" appFile spaFile appBakFile='' xpuiBakFile=''
  local appRollback='' spaRollback='' appBakRollback='' xpuiBakRollback='' infoRollback='' infoFile=''
  local appExisted='' spaExisted='' appBakExisted='' xpuiBakExisted='' infoExisted=''
  local appBakReference="${targetAppBinary}" xpuiBakReference="${targetXpuiSpa}"
  local committing='' committed=''
  cleanup_commit() {
    [[ "${committing}" && -z "${committed}" ]] && {
      protected_restore_destination "${appRollback}" "${targetAppBinary}" "${appExisted}" || appRollback=''
      protected_restore_destination "${spaRollback}" "${targetXpuiSpa}" "${spaExisted}" || spaRollback=''
      protected_restore_destination "${appBakRollback}" "${targetAppBak}" "${appBakExisted}" || appBakRollback=''
      protected_restore_destination "${xpuiBakRollback}" "${targetXpuiBak}" "${xpuiBakExisted}" || xpuiBakRollback=''
      protected_restore_destination "${infoRollback}" "${targetXpuiBak}.info" "${infoExisted}" || infoRollback=''
    }
    protected_remove_files "${appFile}" "${spaFile}" "${appBakFile}" "${xpuiBakFile}" "${infoFile}"
    protected_remove_files "${appRollback}" "${spaRollback}" "${appBakRollback}" "${xpuiBakRollback}" "${infoRollback}"
    return 0
  }
  trap cleanup_commit EXIT
  trap 'trap - EXIT; cleanup_commit; exit 1' HUP INT TERM
  [[ -f "${appBinary}" && -f "${xpuiSpa}" ]] || return 1
  unzip -tqq "${xpuiSpa}" || return 1
  local appReference="${targetAppBinary}" spaReference="${targetXpuiSpa}"
  [[ -f "${appReference}" ]] || appReference="${targetAppBak}"
  [[ -f "${spaReference}" ]] || spaReference="${targetXpuiBak}"
  protected_prepare_file "${appBinary}" "${targetAppBinary}" "${appReference}" appFile || return 1
  protected_prepare_file "${xpuiSpa}" "${targetXpuiSpa}" "${spaReference}" spaFile || return 1
  [[ "${uninstall}" ]] || {
    [[ -e "${targetAppBak}" ]] && appBakReference="${targetAppBak}"
    [[ -e "${targetXpuiBak}" ]] && xpuiBakReference="${targetXpuiBak}"
    protected_prepare_file "${appBak}" "${targetAppBak}" "${appBakReference}" appBakFile || return 1
    protected_prepare_file "${xpuiBak}" "${targetXpuiBak}" "${xpuiBakReference}" xpuiBakFile || return 1
    [[ ! -f "${xpuiBak}.info" ]] || {
      local infoReference="${targetXpuiBak}.info"
      [[ -f "${infoReference}" ]] || infoReference="${xpuiBakReference}"
      protected_prepare_file "${xpuiBak}.info" "${targetXpuiBak}.info" "${infoReference}" infoFile || return 1
    }
  }
  [[ "${platformType}" == "macOS" ]] || {
    stop_client || return 1
    [[ -e "${targetAppBinary}" ]] && appExisted='true'
    [[ -e "${targetXpuiSpa}" ]] && spaExisted='true'
    [[ -e "${targetAppBak}" ]] && appBakExisted='true'
    [[ -e "${targetXpuiBak}" ]] && xpuiBakExisted='true'
    [[ -e "${targetXpuiBak}.info" ]] && infoExisted='true'
    protected_save_destination "${targetAppBinary}" appRollback &&
      protected_save_destination "${targetXpuiSpa}" spaRollback &&
      protected_save_destination "${targetAppBak}" appBakRollback &&
      protected_save_destination "${targetXpuiBak}" xpuiBakRollback &&
      protected_save_destination "${targetXpuiBak}.info" infoRollback || return 1
    committing='true'
  }
  {
    { [[ "${uninstall}" ]] || sudo_run mv -f -- "${appBakFile}" "${targetAppBak}"; } &&
      { [[ "${uninstall}" ]] || sudo_run mv -f -- "${xpuiBakFile}" "${targetXpuiBak}"; } &&
      { [[ -z "${infoFile}" ]] || sudo_run mv -f -- "${infoFile}" "${targetXpuiBak}.info"; } &&
      sudo_run mv -f -- "${appFile}" "${targetAppBinary}" &&
      sudo_run mv -f -- "${spaFile}" "${targetXpuiSpa}"
  } || return 1
  [[ -z "${uninstall}" ]] || {
    sudo_run rm -f -- "${targetAppBak}" "${targetXpuiBak}" "${targetXpuiBak}.info" || return 1
  }
  committed='true'
)

copy_file_mode() {
  perl -e '
    my ($source, $destination) = @ARGV;
    my @st = stat $source or die "stat $source: $!\n";
    chmod($st[2] & 0777, $destination) or die "chmod $destination: $!\n";
  ' -- "$1" "$2"
}

client_backup_record_data() {
  local binaryHash spaHash
  perl -e '$ARGV[0] =~ /\A(?:1(?:\.[0-9]+){3}(?:\.g[0-9a-f]+)?|unknown)\z/
    or die "Error: Invalid backup build identity.\n"' "${3:-unknown}" || return 1
  binaryHash=$(client_sha256 "$1") && spaHash=$(client_sha256 "$2") || return 1
  printf 'spotx-backup-v1\n%s\n%s\n%s\n' "${3:-unknown}" "${binaryHash}" "${spaHash}"
}

client_backup_record_update() {
  local root="$1" binary="$2" spa="$3" record recordVersion prepared=''
  [[ -f "${spa}.info" ]] || return 0
  client_check_paths "${root}" "${binary}" "${spa}" "${spa}.info" || return 1
  linux_working_dir
  record="${workDir}/backup-record"
  recordVersion=$(sed -n '2p' "${spa}.info") || return 1
  [[ "${recordVersion}" != unknown || -z "${backupCreated}" || -z "${detectedClientVer}" ]] || recordVersion="${detectedClientVer}"
  client_backup_record_data "${binary}" "${spa}" "${recordVersion}" > "${record}" || return 1
  cmp -s "${record}" "${spa}.info" && return 0
  protected_prepare_file "${record}" "${spa}.info" "${spa}.info" prepared "${root}" &&
    sudo_run mv -f -- "${prepared}" "${spa}.info" || {
    [[ -z "${prepared}" ]] || sudo_run rm -f -- "${prepared}"
    return 1
  }
}

replace_client_pair() (
  local sources=("$1" "$3") destinations=("$2" "$4") stages=()
  local i stage attempted=-1 complete=''
  cleanup_pair() {
    [[ "${complete}" ]] || {
      for ((i=attempted; i>=0; i--)); do
        stage="${stages[i]}"
        if [[ -f "${stage}/previous" || -L "${stage}/previous" ]]; then
          mv -f "${stage}/previous" "${destinations[i]}" || {
            printf 'Could not restore %s. Its previous copy is in %s/previous.\n' "${destinations[i]}" "${stage}" >&2
            stages[i]=''
          }
        else
          rm -f -- "${destinations[i]}"
        fi
      done
    }
    for stage in "${stages[@]}"; do [[ -z "${stage}" ]] || rm -rf -- "${stage}"; done
    return 0
  }
  trap cleanup_pair EXIT
  trap 'trap - EXIT; cleanup_pair; exit 1' HUP INT TERM
  [[ -z "${5+x}" ]] || destinations+=("${2}.info")
  for ((i=0; i<${#destinations[@]}; i++)); do
    [[ ! -d "${destinations[i]}" ]] || return 1
    stage=$(mktemp -d "${destinations[i]}.spotx.XXXXXXXX") || return 1
    stages+=("${stage}")
    [[ ! -e "${destinations[i]}" && ! -L "${destinations[i]}" ]] || \
      cp -pP "${destinations[i]}" "${stage}/previous" || return 1
    if ((i < 2)); then
      cp "${sources[i]}" "${stage}/new" && copy_file_mode "${sources[i]}" "${stage}/new" || return 1
    else
      client_backup_record_data "${stages[1]}/new" "${stages[0]}/new" "$5" > "${stage}/new" || return 1
    fi
  done
  for ((i=0; i<${#destinations[@]}; i++)); do
    attempted=${i}
    mv -f "${stages[i]}/new" "${destinations[i]}" || return 1
  done
  complete='true'
)

client_copy_files() {
  local action="$1" error
  [[ "${action}" == backup ]] || client_check_backup_version || return 1
  client_check_paths "${appPath}" "${appBinary}" "${xpuiSpa}" "${appBak}" "${xpuiBak}" "${xpuiBak}.info" || return 1
  [[ "${platformType}" == Linux && -z "${stagedInstall}" && "${action}" != backup ]] && { stop_client || return 1; }
  error=$({
    case "${action}" in
      (backup) replace_client_pair "${xpuiSpa}" "${xpuiBak}" "${appBinary}" "${appBak}" "${detectedClientVer}" ;;
      (restore|uninstall)
        replace_client_pair "${xpuiBak}" "${xpuiSpa}" "${appBak}" "${appBinary}" && {
          [[ "${action}" != uninstall ]] || { xpui_remove_dir && rm -f "${appBak}" "${xpuiBak}" "${xpuiBak}.info"; }
        } ;;
      (*) return 1 ;;
    esac
  } 2>&1) && return 0
  [[ "${platformType}" == "macOS" && -z "${stagedInstall}" && "${macRecoveryReady:-}" ]] && macos_permission_retry "${error}" && {
    macos_recovery_restore || return 1
    unset targetAppPath targetAppBinary targetAppBak targetXpuiPath targetXpuiSpa targetXpuiBak
    macos_recovery_begin || return 1
    protected_stage_prepare
    client_copy_files "${action}"
    return
  }
  printf '%s\n' "${error}" >&2
  return 1
}

backup_spotx() {
  unzip -tqq "${xpuiSpa}" || { printf '%s\n' 'Error: The installed SPA is not a valid archive. Backups were preserved.' >&2; return 1; }
  client_copy_files backup || return 1
  backupCreated='true'
}

uninstall_spotx() {
  client_copy_files uninstall
}

client_check_backup_pair() {
  local missing=''
  [[ -f "${appBak}" ]] || missing="${appBak##*/}"
  [[ -f "${xpuiBak}" ]] || missing="${missing:+${missing} and }${xpuiBak##*/}"
  [[ -z "${missing}" ]] && return 0
  [[ -f "${appBak}" || -f "${xpuiBak}" || -f "${xpuiBak}.info" ]] || {
    [[ "${1:-}" == if-present ]] && return 0
    echo -e "${red}Error:${clr} No backup found, exiting...\n" >&2
    return 1
  }
  printf 'Error: Incomplete backup (missing %s). Restore the matching backup pair or reinstall Spotify before patching.\n' "${missing}" >&2
  return 1
}

client_check_backup_version() {
  local backupVersion binaryHash spaHash currentVersion="${detectedClientVer:-unknown}"
  backupBuild=''
  client_check_backup_pair || return 1
  unzip -tqq "${xpuiBak}" || {
    printf '%s\n' 'Error: The SPA backup is not a valid archive. Backups were preserved.' >&2
    return 1
  }
  [[ ! -e "${xpuiBak}.info" && ! -L "${xpuiBak}.info" ]] || {
    client_check_paths "${appPath}" "${appBak}" "${xpuiBak}" "${xpuiBak}.info" || return 1
    binaryHash=$(client_sha256 "${appBak}") && spaHash=$(client_sha256 "${xpuiBak}") || return 1
    backupVersion=$(perl -e '
      my ($info, @hashes) = @ARGV;
      open my $f, "<", $info or die "$info: $!\n";
      my @record = <$f>; chomp @record;
      @record == 4 && $record[0] eq "spotx-backup-v1"
        && $record[1] =~ /\A(?:1(?:\.[0-9]+){3}(?:\.g[0-9a-f]+)?|unknown)\z/
        && $record[2] =~ /\A[0-9a-f]{64}\z/ && $record[3] =~ /\A[0-9a-f]{64}\z/
        or die "Error: Invalid backup record. Backups were preserved.\n";
      $hashes[0] eq $record[2] && $hashes[1] eq $record[3]
        or die "Error: Backup contents do not match their record. Backups were preserved.\n";
      print $record[1];
    ' "${xpuiBak}.info" "${binaryHash}" "${spaHash}") || return 1
    backupBuild="${backupVersion}"
    [[ "${1:-}" == inspect ]] && return 0
    [[ "${currentVersion}" == unknown || "${backupVersion}" == unknown || "${backupVersion}" == "${currentVersion}" ]] || {
      printf 'Error: Backup build %s cannot be matched to client %s. Backups were preserved.\n' "${backupVersion}" "${currentVersion}" >&2
      return 1
    }
    [[ "${currentVersion}" != unknown && "${backupVersion}" != unknown ]] || \
      printf '%s\n' 'Warning: The client build could not be verified. Backup hashes were verified.' >&2
    return 0
  }
  backupVersion=$(unzip -p "${xpuiBak}" xpui.js xpui-snapshot.js 2>/dev/null | \
    perl -ne 'if (/\b(1\.[0-9]+\.[0-9]+\.[0-9]+)\.g[0-9a-f]+/) { print $1; exit }')
  backupBuild="${backupVersion:-unknown}"
  [[ "${1:-}" == inspect ]] && return 0
  [[ -z "${backupVersion}" || "${currentVersion}" == unknown || "${backupVersion}" == "${currentVersion%%.g*}" ]] || {
    printf 'Error: Backups belong to Spotify %s, but the installed client is %s. Backups were preserved.\n' "${backupVersion}" "${currentVersion}" >&2
    return 1
  }
  [[ -z "${cleanAB}" ]] || {
    [[ -n "${backupVersion}" ]] && cmp -s "${appBinary}" "${appBak}" || {
      printf '%s\n' 'Error: The executable appears unpatched, but these older backups cannot be matched to this build. Backups were preserved. Replace Spotify, then run SpotX-Bash before opening it.' >&2
      return 1
    }
  }
  [[ -n "${backupVersion}" ]] || \
    printf '%s\n' 'Warning: These older backups have no build record. Continuing with the legacy restore path; their build could not be verified.' >&2
}

run_uninstall_check() {
  [[ "${uninstallSpotx}" ]] && {
    client_lock_acquire || exit 1
    client_check_backup_pair || exit 1
    check_write_permission "${appPath}" "${appBinary}" "${xpuiPath}" "${xpuiSpa}"
    [[ "${platformType}" == "macOS" ]] && { macos_recovery_begin || exit 1; }
    [[ "${stagedInstall}" ]] && protected_stage_prepare
    uninstall_spotx || {
      echo -e "\n${red}Error:${clr} Client restore or backup cleanup failed. See the error above.\n" >&2
      exit 1
    }
    [[ "${stagedInstall}" ]] && {
      protected_commit 'true' || {
        echo -e "\n${red}Error:${clr} Failed to restore client. See the error above.\n" >&2
        exit 1
      }
    }
    [[ "${platformType}" == "macOS" ]] && {
      macos_codesign
      macos_recovery_finish || exit 1
    }
    printf "\xE2\x9C\x94\x20\x46\x69\x6E\x69\x73\x68\x65\x64\x20\x75\x6E\x69\x6E\x73\x74\x61\x6C\x6C\n\n"
    exit 0
  }
}

prepare_interactive_input() {
  interactiveInput='none'
  [[ "${nonInteractive}" ]] && {
    [[ "${notInstalled}" && -z "${installMac}" && -z "${installDeb}" ]] && {
      echo -e "\n${red}Error:${clr} Client not found and interactive setup is disabled.\n" >&2
      echo -e "Install Spotify first or use the appropriate '--installmac' or '--installdeb' option.\n" >&2
      return 1
    }
    return 0
  }
  [[ -t 0 ]] && { interactiveInput='stdin'; return 0; }
  { : </dev/tty; } 2>/dev/null && {
    interactiveInput='tty'
    return 0
  }
  [[ "${interactiveRequested}" || ( "${notInstalled}" && -z "${installMac}" && -z "${installDeb}" ) ]] && {
    echo -e "\n${red}Error:${clr} Interactive setup requires a terminal.\n" >&2
    echo -e "For automated environments, use '--noninteractive' with the required installation/options.\n" >&2
    return 1
  }
  return 0
}

read_yn() {
  local yn
  while : ; do
    case "${interactiveInput}" in
        tty) read -r -p "$*" yn </dev/tty ;;
      stdin) read -r -p "$*" yn ;;
          *) return 1 ;;
    esac || { printf '\nInteractive setup canceled.\n' >&2; exit 130; }
    case "$yn" in
      [Yy]* ) return 0 ;;
      [Nn]* ) return 1 ;;
          * ) echo "Please enter [y]es or [n]o." ;;
    esac
  done
}

run_interactive_check() {
  [[ "${interactiveMode}" ]] && {
    prepare_interactive_input || exit 1
    [[ "${platformType}" == "macOS" && "${legacyMac}" && "${notInstalled}" ]] && macos_legacy_notice
    [[ "${interactiveInput}" == "none" ]] && return 0
    printf "\xE2\x9C\x94\x20\x53\x74\x61\x72\x74\x65\x64\x20\x69\x6E\x74\x65\x72\x61\x63\x74\x69\x76\x65\x20\x6D\x6F\x64\x65\x20\x5B\x65\x6E\x74\x65\x72\x20\x79\x2F\x6E\x5D\n\n"
    [[ "${platformType}" == "macOS" && "${versionVar}" && "${hostArch}" != unknown && -z "${installMac+x}" ]] && { read_yn "Download & install client ${versionVar}? " && { installClient='true'; installMac='true'; }; }
    [[ "${platformType}" == "Linux" && -z "${installDeb+x}" && "${notInstalled}" ]] && { read_yn "Download & install client ${downloadVer} deb pkg? " && installDeb='true' clientVer="${downloadVer}"; }
    [[ "${notInstalled}" && -z "${installMac}" && -z "${installDeb}" ]] && { printf '%s\n' 'Installation declined.'; exit 0; }
    local promptVer="${clientVer}"
    [[ "${installDeb}" ]] && promptVer="${downloadVer}"
    [[ "${platformType}" == "macOS" ]] && {
      [[ "${installMac}" ]] && promptVer="${versionVar%%.g*}"
      [[ -z "${blockUpdates}" ]] && read_yn "Block client auto-updates? " && blockUpdates='true'
    }
    [[ -z "${clearCache}" && -d "${cachePath}" ]] && read_yn "Clear client app cache? " && clearCache='true'
    [[ -z "${oldUi}" ]] && (($(ver "${promptVer}") >= $(ver "1.1.93.896") && $(ver "${promptVer}") <= $(ver "1.2.13.661"))) && {
      read_yn "Enable new home screen UI? " || oldUi='true'
    }
    [[ -z "${devMode}" ]] && (($(ver "${promptVer}") >= $(ver "1.1.84.716"))) &&
      read_yn "Enable developer mode? " && devMode='true'
    [[ -z "${hideNonMusic}" ]] && (($(ver "${promptVer}") >= $(ver "1.1.70.610"))) &&
      read_yn "Hide non-music categories on home screen? " && hideNonMusic='true'
    [[ -z "${lyricsBg}" ]] && (($(ver "${promptVer}") >= $(ver "1.2.0.1165"))) &&
      read_yn "Set lyrics background color to black? " && lyricsBg='true'
    echo
  }
}

sudo_check() {
  ((EUID == 0)) && return 0
  command -v sudo &> /dev/null || {
    echo -e "\n${red}Error:${clr} sudo command not found. Install sudo or run this script as root.\n" >&2
    exit 1
  }
  sudo -n true &> /dev/null || {
    [[ "${nonInteractive}" ]] && {
      echo -e "\n${red}Error:${clr} Sudo permission is required. Authorize sudo before running with '--noninteractive'.\n" >&2
      exit 1
    }
    printf '%s\n%s\n' "${1:-This script requires sudo permission to install the client.}" 'Please enter your sudo password...'
    sudo -v || {
      echo -e "\n${red}Error:${clr} Failed to obtain sudo permission. Exiting...\n" >&2
      exit 1
    }
  }
}

cleanup_temp_dirs() {
  [[ "${runtimePid:-}" == "$$" ]] || return 0
  trap '' HUP INT TERM
  macos_probe_cleanup
  [[ "${xpuiTempCreated:-}" && -n "${xpuiDir:-}" && -d "${xpuiDir}" && "${xpuiDir##*/}" == "xpui" ]] && xpui_remove_dir
  macos_recovery_restore
  [[ -n "${macInstallTemp:-}" && -d "${macInstallTemp}" && "${macInstallTemp%/*}" == "${installPath:-}" && "${macInstallTemp##*/}" == .spotx-install.* ]] && rm -rf -- "${macInstallTemp}"
  [[ -n "${workDir:-}" && -d "${workDir}" && "${workDir##*/}" == spotx-bash.* ]] && rm -rf -- "${workDir}"
  [[ "${debTempDir:-}" == /var/tmp/spotx-deb.???????? && -d "${debTempDir}" ]] && rm -rf -- "${debTempDir}"
  [[ -n "${spaTempDir:-}" && -d "${spaTempDir}" && "${spaTempDir##*/}" == .spotx-spa.* ]] && rm -rf -- "${spaTempDir}"
  client_lock_release
}

linux_working_dir() {
  local tempBase="${TMPDIR:-/tmp}"
  [[ -n "${workDir:-}" && -d "${workDir}" && "${workDir##*/}" == spotx-bash.* ]] && return
  [[ "${tempBase}" == /* && -d "${tempBase}" && -w "${tempBase}" ]] || tempBase="/tmp"
  workDir=$(mktemp -d "${tempBase%/}/spotx-bash.XXXXXXXX") || {
    echo -e "${red}Error:${clr} Failed to create temporary working directory.\n" >&2
    exit 1
  }
  chmod 700 "${workDir}" || {
    echo -e "${red}Error:${clr} Failed to secure temporary working directory.\n" >&2
    exit 1
  }
}

linux_deb_download_progress() {
  local event item percent message step=10 last=-1 format='%3d%%\n'
  [[ -t 1 ]] && { step=1; format='\r%3d%%'; }
  while IFS=: read -r event item percent message; do
    [[ "${event}" == dlstatus && "${percent}" =~ ^([0-9]{1,3})(\.[0-9]+)?$ ]] || continue
    percent=$((10#${BASH_REMATCH[1]}))
    ((percent <= 100 && percent / step > last)) || continue
    printf "${format}" "${percent}"
    last=$((percent / step))
  done
  [[ -t 1 && "${last}" -ge 0 ]] && printf '\n'
  return 0
}

linux_deb_download() (
  cd "${debTempDir}" || exit 1
  if [[ "${debug}" ]]; then
    apt-get "${debAptOptions[@]}" download "spotify-client:amd64=${debVersion}"
  else
    printf '%s\n' 'Downloading Spotify...'
    set -o pipefail
    {
      apt-get -q=2 -o APT::Status-Fd=3 "${debAptOptions[@]}" download "spotify-client:amd64=${debVersion}" 3>&1 >&4 | linux_deb_download_progress
    } 4>&1
  fi
)

linux_deb_install() {
  client_lock_acquire || exit 1
  sudo_check
  local protectedInstall='true' aptEnv=() aptFlags=() aptQuiet=()
  [[ "${debug}" ]] || aptQuiet=(-q=2)
  [[ "${nonInteractive}" ]] && {
    aptEnv=(DEBIAN_FRONTEND=noninteractive)
    aptFlags=(-o 'Dpkg::Options::=--force-confdef' -o 'Dpkg::Options::=--force-confold')
  }
  debTempDir=$(mktemp -d /var/tmp/spotx-deb.XXXXXXXX) || {
    echo -e "\n${red}Error:${clr} Failed to create temporary package directory.\n" >&2
    exit 1
  }
  linux_deb_download || {
    echo -e "\n${red}Error:${clr} Could not download the verified Spotify package.\n" >&2
    exit 1
  }
  local packages=("${debTempDir}"/spotify-client_*_amd64.deb)
  [[ "${#packages[@]}" == 1 && -f "${packages[0]}" ]] || {
    echo -e "\n${red}Error:${clr} Expected one downloaded Spotify package.\n" >&2
    exit 1
  }
  chmod 644 "${packages[0]}" && chmod 711 "${debTempDir}" || {
    echo -e "\n${red}Error:${clr} Could not make the Spotify package readable by APT.\n" >&2
    exit 1
  }
  stop_client || exit 1
  printf "\xE2\x9C\x94\x20\x44\x6F\x77\x6E\x6C\x6F\x61\x64\x65\x64\x20\x61\x6E\x64\x20\x69\x6E\x73\x74\x61\x6C\x6C\x69\x6E\x67\x20\x53\x70\x6F\x74\x69\x66\x79\n"
  sudo_run env "${aptEnv[@]}" apt-get "${aptQuiet[@]}" "${aptFlags[@]}" -y --reinstall --allow-downgrades --no-remove --no-install-recommends install "${packages[0]}" || {
    echo -e "\n${red}Error:${clr} Client install failed. Exiting...\n" >&2
    exit 1
  }
  [[ "$(dpkg-query -W -f='${db:Status-Status} ${Version}' spotify-client:amd64)" == "installed ${debVersion}" ]] || {
    echo -e "\n${red}Error:${clr} Could not confirm the requested Spotify package was installed.\n" >&2
    exit 1
  }
  [[ -e "${appBak}" || -e "${xpuiBak}" || -e "${xpuiBak}.info" || -d "${xpuiDir}" ]] && {
    (set -o pipefail
      [[ -f "${appBinary}" && -s "${appBinary}" && -x "${appBinary}" && -f "${xpuiSpa}" ]] && cd / &&
        dpkg-query --control-show spotify-client:amd64 md5sums |
          awk -v bin="${appBinary#/}" -v spa="${xpuiSpa#/}" '
            length($1) != 32 || $1 !~ /^[0-9a-f]+$/ { next }
            $2 == bin { binary++; print }
            $2 == spa { archive++; print }
            END { exit !(binary == 1 && archive == 1) }' |
          md5sum -c - >/dev/null
    ) || { printf '%s\n' 'Error: Could not verify the installed Spotify files. Backups were preserved.' >&2; exit 1; }
  }
  sudo_run rm -f -- "${appBak}" "${xpuiBak}" "${xpuiBak}.info" &&
    sudo_run rm -rf -- "${xpuiDir}" || { echo -e "${red}Error:${clr} Could not clean the previous installation." >&2; exit 1; }
  printf "\xE2\x9C\x94 Installed in '%s'\n" "${installOutput}"
  clientVer="${downloadVer}"
  detectedClientVer="${downloadVer}"
  unset notInstalled versionFailed
}

macos_client_install() {
  client_lock_acquire || exit 1
  local downloadPath stagedApp stagedVer
  [[ ! -L "${appPath}" ]] || {
    macos_resolve_bundle || exit 1
    [[ -f "${appBinary}" && -f "${appPath}/Contents/Info.plist" ]] || {
      printf 'Error: The Spotify.app symlink points to an invalid Spotify bundle: %s\n' "${appPath}" >&2
      exit 1
    }
    installPath=$(dirname "${appPath}") || exit 1
    installOutput="${installPath}"
  }
  [[ ! -w "${installPath}" ]] && {
    echo -e "${red}Error:${clr} SpotX-Bash does not have write permission in ${installOutput}.\nConfirm permissions or set custom install path to writable directory.\n" >&2
    exit 1
  }
  linux_working_dir
  downloadPath="${workDir}/spotify.tbz"
  curl -q --progress-bar -f -C - --retry 5 -o "${downloadPath}" "${grab3}" || {
    echo -e "\n${red}Error:${clr} Client download failed\n" >&2
    exit 1
  }
  tar -tf "${downloadPath}" >/dev/null 2>&1 || {
    echo -e "\n${red}Error:${clr} Downloaded client archive is corrupt or incomplete. Exiting...\n" >&2
    exit 1
  }
  printf "\xE2\x9C\x94\x20\x44\x6F\x77\x6E\x6C\x6F\x61\x64\x65\x64\x20\x61\x6E\x64\x20\x69\x6E\x73\x74\x61\x6C\x6C\x69\x6E\x67\x20\x53\x70\x6F\x74\x69\x66\x79\n"
  macInstallTemp=$(mktemp -d "${installPath}/.spotx-install.XXXXXXXX") || {
    echo -e "\n${red}Error:${clr} Client install failed. Exiting...\n" >&2
    exit 1
  }
  stagedApp="${macInstallTemp}/Spotify.app"
  mkdir -p "${stagedApp}" &&
    tar -xpf "${downloadPath}" -C "${stagedApp}" &&
    [[ -x "${stagedApp}/Contents/MacOS/Spotify" ]] &&
    [[ -f "${stagedApp}/Contents/Info.plist" ]] &&
    [[ -f "${stagedApp}/Contents/Resources/Apps/xpui.spa" ]] || {
    echo -e "\n${red}Error:${clr} Client install failed. Exiting...\n" >&2
    exit 1
  }
  stagedVer=$(defaults read "${stagedApp}/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null) || stagedVer=''
  [[ -n "${stagedVer}" && ( "${stagedVer}" == "${versionVar%%.g*}" || "${stagedVer}" == "${versionVar}" ) ]] || {
    printf 'Error: Downloaded Spotify version %s does not match requested version %s.\n' "${stagedVer:-unknown}" "${versionVar}" >&2
    exit 1
  }
  macInstallTarget="${appPath}"
  macInstallSource="${stagedApp}"
  macos_bind_bundle "${stagedApp}"
  rm -f -- "${downloadPath}"
  clientVer="${stagedVer%%.g*}"
  detectedClientVer="${clientVer}"
  unset notInstalled versionFailed
}

run_install_check() {
  [[ "${installClient}" ]] && {
    [[ "${installDeb}" ]] && linux_deb_install
    [[ "${installMac}" ]] && macos_client_install
  }
}

macos_codesign() {
  local bundlePath="${targetAppPath:-${appPath}}" signingError
  client_check_paths "${bundlePath}" "${bundlePath}/Contents/MacOS/Spotify" \
    "${bundlePath}/Contents/Resources/Apps/xpui.spa" "${bundlePath}/Contents/MacOS/Spotify.bak" \
    "${bundlePath}/Contents/Resources/Apps/xpui.bak" "${bundlePath}/Contents/Resources/Apps/xpui.bak.info" || exit 1
  [[ "${SPOTX_BUILD_MODE}" ]] || macos_check_bundle_links "${bundlePath}" || exit 1
  sudo_run /usr/bin/xattr -cr "${bundlePath}" || {
    echo -e "\n${red}Error:${clr} Failed to clear Spotify security attributes. Exiting...\n" >&2
    exit 1
  }
  [[ "${skipCodesign}" ]] && {
    client_backup_record_update "${bundlePath}" "${bundlePath}/Contents/MacOS/Spotify.bak" "${bundlePath}/Contents/Resources/Apps/xpui.bak" || exit 1
    return
  }
  [[ ! -f "${bundlePath}/Contents/Resources/Apps/xpui.bak.info" ]] || linux_working_dir
  signingError=$({ sudo_run /usr/bin/codesign -f --deep -s - "${bundlePath}" &&
    client_backup_record_update "${bundlePath}" "${bundlePath}/Contents/MacOS/Spotify.bak" "${bundlePath}/Contents/Resources/Apps/xpui.bak" &&
    { [[ ! -f "${bundlePath}/Contents/Resources/Apps/xpui.bak.info" ]] || sudo_run /usr/bin/codesign -f -s - "${bundlePath}"; } &&
    /usr/bin/codesign --verify --deep --strict "${bundlePath}"; } 2>&1) || {
    printf '%s\n' "${signingError}" >&2
    echo -e "\n${red}Error:${clr} Failed to codesign Spotify. Exiting...\n" >&2
    exit 1
  }
  printf "\xE2\x9C\x94\x20\x43\x6F\x64\x65\x73\x69\x67\x6E\x65\x64\x20\x53\x70\x6F\x74\x69\x66\x79\n"
}

run_cache_check() {
  [[ "${clearCache}" ]] && {
    [[ -n "${cachePath}" && -d "${cachePath}" ]] && {
      stop_client || exit 1
      rm -rf "${cachePath}/Browser" 2>/dev/null
      rm -rf "${cachePath}/Data" 2>/dev/null
      rm -rf "${cachePath}/Default/Local Storage/leveldb" 2>/dev/null
      rm -rf "${cachePath}/public.ldb" 2>/dev/null
      rm "${cachePath}/LocalPrefs.json" 2>/dev/null
      printf "\xE2\x9C\x94\x20\x43\x6C\x65\x61\x72\x65\x64\x20\x61\x70\x70\x20\x63\x61\x63\x68\x65\n"
    } || echo -e "${yellow}Warning:${clr} Cache directory not found, skipping cache clear.\n" >&2
  }
}

client_check_version() {
  [[ "${clientVer}" ]] || return 0
  (($(ver "${clientVer}") < $(ver "1.1.59.710"))) && { echo -e "${red}Error:${clr} ${clientVer} not supported by SpotX-Bash\n" >&2; exit 1; }
  [[ "${platformType}" == "macOS" && "${legacyMac}" ]] && (($(ver "${clientVer}") > $(ver "${legacyMaxVer}"))) && macos_legacy_notice "toohigh"
  return 0
}

final_setup_check() {
  [[ "${notInstalled}" ]] && { echo -e "${red}Error:${clr} Client not found\n" >&2; exit 1; }
  [[ ! -f "${appBinary}" || ! -s "${appBinary}" || ! -r "${appBinary}" || ! -x "${appBinary}" ]] && { echo -e "${red}Error:${clr} Client executable not found or invalid.\nReinstall client then try again.\n" >&2; exit 1; }
  [[ "${platformType}" == "macOS" ]] && macos_client_arch
  [[ ! -f "${xpuiSpa}" ]] && { echo -e "${red}Error:${clr} Detected a modified client installation!\nReinstall client then try again.\n" >&2; exit 1; }
  client_check_version
}

patch_failed() {
  printf 'Error: Failed to patch %s.\n' "$1" >&2
  [[ "${stagedInstall}" || "${macRecoveryReady}" ]] || {
    uninstall_spotx && printf '%s\n' 'Original client restored.' >&2 ||
      printf '%s\n' 'Could not restore the client. Backups were preserved.' >&2
  }
  exit 1
}

append_css() {
  printf "$@" >> "${xpuiCss}" || patch_failed "${xpuiCss##*/}"
}

perlVar() {
  local cmd a f p count
  patchMatches=0
  for cmd in "$@"; do
    IFS='&' read -r -a a <<< "${cmd}"
    { { [[ -z "${a[5]}" ]] || (( $(ver "${clientVer}") >= $(ver "${a[5]}") )); } &&
      { [[ -z "${a[6]}" ]] || (( $(ver "${clientVer}") <= $(ver "${a[6]}") )); } &&
      { [[ -z "${a[7]}" ]] || [[ "${a[7]}" =~ (^|\|)"${platformType}"($|\|) ]]; } &&
      { [[ -z "${a[8]}" ]] || [[ "${a[8]}" =~ (^|\|)"${archVar}"($|\|) ]]; }
    } || continue
    f="${a[4]}"
    p="${!f}"
    [[ ! -f "${p}" ]] && {
      [[ ! -e "${p}" && "${f}" != appBinary && "${f}" != xpuiJs ]] || patch_failed "${a[0]} (${p##*/})"
      [[ "${debug}" && "${devMode}" && "${t}" ]] && echo -e "${red}Error:${clr} ${a[0]} invalid entry"
      continue
    }
    count=$(perl -0777pi -w -Mwarnings=FATAL,inplace,io -e 'BEGIN { $c = 0 } $c += s&'"${a[1]}"'&'"${a[2]}"'&'"${a[3]}"'; END { print STDOUT $c }' "${p}") ||
      patch_failed "${a[0]} (${p##*/})"
    patchMatches=$((patchMatches + count))
    [[ "${debug}" && "${devMode}" && "${t}" ]] || continue
    [[ "${count}" == 0 ]] && echo -e "${yellow}Warning:${clr} ${a[0]} missing" ||
      { [[ "${a[9]}" && "${count}" != "${a[9]}" ]] && echo -e "${yellow}Warning:${clr} ${a[0]} ${a[9]}, ${count}"; }
  done
  return 0
}

check_already_patched() {
  [[ -f "${appBak}" && -f "${xpuiBak}" && -z "${cleanAB}" && -z "${forceSpotx+x}" ]] || return 0
  client_spa_has_spotx '//# SpotX was here' || {
    printf '%s\n' 'Error: Backups exist, but the installed UI is missing the SpotX marker. Use -f to restore and repatch.' >&2
    exit 1
  }
  printf "\xE2\x9C\x94\x20\x44\x65\x74\x65\x63\x74\x65\x64\x20\x62\x61\x63\x6B\x75\x70\n"
  echo -e "\n${yellow}Warning:${clr} SpotX-Bash has already been installed." >&2
  echo -e "Use the '-f' flag to force SpotX-Bash to run.\n" >&2
  case "${platformType}" in
    macOS) macos_autoupdate_check || exit 1 ;;
    *) xpui_remove_dir || exit 1 ;;
  esac
  run_cache_check
  printf "\xE2\x9C\x94\x20\x46\x69\x6E\x69\x73\x68\x65\x64\n\n"
  exit 0
}

client_spa_has_spotx() {
  LC_ALL=C grep -Fq "${1:-SpotX}" < <(unzip -p "${xpuiSpa}" xpui.js xpui-snapshot.js 2>/dev/null)
}

xpui_detect() {
  [[ -f "${appBak}" || -f "${xpuiBak}" ]] && {
    [[ "${cleanAB}" ]] && {
      client_check_backup_version inspect || {
        printf '%s\n' 'Error: Existing backups could not be verified. Backups were preserved.' >&2
        exit 1
      }
      [[ "${detectedClientVer}" && "${backupBuild}" != unknown && "${detectedClientVer}" != "${backupBuild}" ]] && {
        client_spa_has_spotx && {
          printf '%s\n' 'Error: Client versions differ, but the installed SPA still contains SpotX. Backups were preserved. Reinstall Spotify before patching.' >&2
          exit 1
        }
        backupAction='refresh'
        return 0
      }
      [[ "${forceSpotx}" || ( "${detectedClientVer}" && "${backupBuild}" == "${detectedClientVer}" ) ]] || {
        client_check_backup_version >/dev/null 2>&1 && {
          printf '%s\n' 'Error: A client update could not be confirmed. Backups were preserved. Use -f to restore and repatch the existing backup, or reinstall Spotify.' >&2
        } || {
          printf '%s\n' 'Error: Existing backups could not be matched to this client. Backups were preserved. Replace Spotify, then run SpotX-Bash before opening it.' >&2
        }
        exit 1
      }
    }
    [[ "${cleanAB}" || "${forceSpotx}" ]] && {
      client_copy_files restore || { printf '%s\n' 'Error: Failed to restore client backups. Backups were preserved.' >&2; exit 1; }
      printf "\xE2\x9C\x94\x20\x44\x65\x74\x65\x63\x74\x65\x64\x20\x26\x20\x72\x65\x73\x74\x6F\x72\x65\x64\x20\x62\x61\x63\x6B\x75\x70\n"
      return 0
    }
    check_already_patched
  }
  client_spa_has_spotx && {
    printf '%s\n' 'Error: SpotX was detected in the installed SPA without a usable backup. Reinstall Spotify before patching.' >&2
    exit 1
  }
  backupAction='create'
}

snapshot_check() {
  [[ ! -f "${xpuiJs}" && -f "${xpuiSnapshotJs}" ]] && {
    [[ "${debug}" ]] && printf "\xE2\x9C\x94\x20\x44\x65\x74\x65\x63\x74\x65\x64\x20\x53\x6E\x61\x70\x73\x68\x6F\x74${clr}\n"
    
    perl -e '
      use strict;
      use warnings;
      use Encode qw(decode encode);

      sub read_raw {
        my ($path) = @_;
        open my $fh, "<:raw", $path or die "$path: $!\n";
        my $size = -s $fh // die "$path: $!\n";
        my $read = read($fh, my $data, $size);
        defined $read && $read == $size or die "Could not read $path in full\n";
        close $fh or die "$path: $!\n";
        return $data;
      }

      my ($snapshot, $stub, $client) = @ARGV;
      my $bin_content = read_raw($snapshot);
      substr($bin_content, 0, 2) eq "\xFF\xFE" || (length($bin_content) > 100 && substr($bin_content, 1, 1) eq "\x00")
        or die "Unrecognized snapshot header in $snapshot\n";
      my $start = index($bin_content, encode("UTF-16LE", "var __webpack_modules__={"));
      $start >= 0 or die "Snapshot module table not found\n";
      my $trailer = encode("UTF-16LE", "\n//# sourceMappingURL=xpui-modules.js.map");
      pos($bin_content) = $start;
      $bin_content =~ /\Q$trailer\E(?![!-~]\x00)/g or die "Snapshot source-map comment not found\n";
      my $modules = decode("UTF-16LE", substr($bin_content, $start, pos($bin_content) - $start));

      if (length $client) {
        my %versions;
        while ($modules =~ /(?: \bclientVersion: |
            \.searchParams\.append\("platform","desktop"\), [\w\$]+ \.searchParams\.append\("version", )
            "(1(?:\.[0-9]+){3})\.g[0-9a-f]+"/gx) {
          $versions{$1} = 1;
        }
        my ($version) = keys %versions;
        die "Snapshot belongs to Spotify $version, but the installed client is $client.\n"
          if keys(%versions) == 1 && $version ne $client;
      }

      my $bootstrap = read_raw($stub);
      open my $out, ">:raw", $stub or die "$stub: $!\n";
      print {$out} encode("UTF-8", $modules), "\n", $bootstrap or die "$stub: $!\n";
      close $out or die "$stub: $!\n";
    ' "${snapshotBinary}" "${xpuiSnapshotJs}" "${detectedClientVer}" || {
      echo -e "\n${red}Error:${clr} Snapshot processing failed\n" >&2
      exit 1
    }
    
    xpuiCss="${xpuiDir}/xpui-snapshot.css"
    xpuiJs="${xpuiSnapshotJs}"
  }
}

xpui_remove_dir() {
  rm -rf -- "${xpuiDir}" 2>/dev/null && return 0
  [[ "${xpuiTempCreated}" ]] && find -P "${xpuiDir}" -type d -exec chmod u+rwx {} \;
  rm -rf -- "${xpuiDir}"
}

xpui_reset_dir() {
  xpui_remove_dir && mkdir -- "${xpuiDir}" || {
    printf 'Error: Could not prepare a clean extraction directory: %s\n' "${xpuiDir}" >&2
    exit 1
  }
  xpuiTempCreated='true'
}

xpui_open() {
  xpui_reset_dir
  unzip -qq "${xpuiSpa}" -d "${xpuiDir}" 2>/dev/null || {
    xpui_reset_dir
    unzip -qq "${xpuiSpa}" -x / -d "${xpuiDir}"
  } || {
    echo -e "\n${red}Error:${clr} Failed to unpack xpui.spa. Reinstall client. Exiting...\n" >&2
    exit 1
  }
  snapshot_check
  [[ -f "${xpuiJs}" && -s "${xpuiJs}" ]] || {
    printf 'Error: %s is missing or empty in xpui.spa. Reinstall Spotify before patching.\n' "${xpuiJs##*/}" >&2
    exit 1
  }
  [[ "${versionFailed}" && -z "${forceVer+x}" || -z "${forceVer+x}" && "${debug}" && "${devMode}" && "${t}" ]] && {
    clientVer=$(perl -ne 'if (/[Vv]ersion[:=,\x22]{1,3}(1\.[0-9]+\.[0-9]+\.[0-9]+)\.g[0-9a-f]+/) { print $1; exit }' "${xpuiJs}")
    [[ -z "${clientVer}" && "${debug}" && "${devMode}" && "${t}" ]] && {
      echo -e "${red}Error:${clr} Empty client version\n" >&2
      exit 1
    }
    [[ -z "${clientVer}" ]] || detectedClientVer="${clientVer}"
    [[ -z "${clientVer}" ]] && {
      clientVer="${sxbVer}"
      [[ "${platformType}" == "macOS" && "${legacyMac}" ]] && clientVer="${legacyMaxVer}"
      unknownVer='true'
      echo -e "\n${red}Warning:${clr} Client version not detected, some features may not be applied\n" >&2
    } || {
      client_check_version
    }
    [[ -z "${unknownVer+x}" ]] && (( $(ver "${clientVer}") <= $(ver "${sxbVer}") && $(ver "${clientVer}") > $(ver "0") )) && printf "\xE2\x9C\x94\x20\x44\x65\x74\x65\x63\x74\x65\x64\x20\x53\x70\x6F\x74\x69\x66\x79\x20${green}${clientVer}${clr}\n"
    [[ -z "${unknownVer+x}" ]] && (( $(ver "${clientVer}") > $(ver "${sxbVer}") )) && printf "\xE2\x9C\x94\x20\x44\x65\x74\x65\x63\x74\x65\x64\x20\x53\x70\x6F\x74\x69\x66\x79\x20${red}${clientVer}${clr}\n"
  }
  grep -Fq "SpotX" "${xpuiJs}" && {
    echo -e "\n${red}Error:${clr} Detected SpotX-Bash in client content. Backups were preserved. Reinstall client. Exiting...\n" >&2
    exit 1
  }
}

run_core_start() {
  local backupAction=''
  client_lock_acquire || exit 1
  final_setup_check
  client_check_backup_pair if-present || exit 1
  [[ "${platformType}" == "macOS" ]] && check_already_patched
  check_write_permission "${appPath}" "${appBinary}" "${xpuiPath}" "${xpuiSpa}"
  [[ "${platformType}" == "macOS" ]] && { macos_recovery_begin || exit 1; }
  [[ "${stagedInstall}" ]] && protected_stage_prepare
  [[ "${platformType}" == "Linux" ]] && check_already_patched
  xpui_detect
  xpui_open
  [[ "${platformType}" == Linux && -z "${stagedInstall}" ]] && { stop_client || exit 1; }
  [[ "${backupAction}" ]] && {
    backup_spotx || { printf 'Error: Failed to %s client backup.\n' "${backupAction}" >&2; exit 1; }
    printf "\xE2\x9C\x94\x20\x43\x72\x65\x61\x74\x65\x64\x20\x62\x61\x63\x6B\x75\x70\n"
    [[ "${xpuiTempCreated}" ]] || xpui_open
  }
  (($(ver "${clientVer}") > $(ver "1.2.56.9999"))) && vendorXpuiJs="${xpuiJs}"
}

run_patches() {
  local patchMatches
  perlVar "${aoEx[@]}"
  perlVar "${naEx[@]}"
  [[ "${paidPremium}" ]] && printf "\xE2\x9C\x94\x20\x44\x65\x74\x65\x63\x74\x65\x64\x20\x70\x72\x65\x6D\x69\x75\x6D\x2D\x74\x69\x65\x72\x20\x70\x6C\x61\x6E\n" || {
    perlVar "${freeEx[@]}"
    append_css '\n%s\n%s\n%s\n%s' "${hideDLIcon}" "${hideDLMenu}" "${hideDLQual}" "${hideVeryHigh}"
    printf "\xE2\x9C\x94\x20\x41\x70\x70\x6C\x69\x65\x64\x20\x66\x72\x65\x65\x2D\x74\x69\x65\x72\x20\x70\x6C\x61\x6E\x20\x70\x61\x74\x63\x68\x65\x73\n"
  }
  [[ "${devMode}" ]] && (($(ver "${clientVer}") >= $(ver "1.1.84.716"))) && {
    perlVar "${devEx[@]}"
    printf "\xE2\x9C\x94\x20\x45\x6E\x61\x62\x6C\x65\x64\x20\x64\x65\x76\x65\x6C\x6F\x70\x65\x72\x20\x6D\x6F\x64\x65\n"
  }
  [[ "${excludeExp}" ]] && printf "\xE2\x9C\x94\x20\x53\x6B\x69\x70\x70\x65\x64\x20\x65\x78\x70\x65\x72\x69\x6D\x65\x6E\x74\x61\x6C\x20\x66\x65\x61\x74\x75\x72\x65\x73\n" || {
    perlVar "${expEx[@]}"
    [[ "${paidPremium}" ]] && perlVar "${premiumExpEx[@]}"
    [[ -z "${hideNonMusic+x}" ]] && perlVar 'enableHomeSubfeeds&Enable Subfeed filter chips on home",default:\K!1&true&s&xpuiJs'
    printf "\xE2\x9C\x94\x20\x45\x6E\x61\x62\x6C\x65\x64\x20\x65\x78\x70\x65\x72\x69\x6D\x65\x6E\x74\x61\x6C\x20\x66\x65\x61\x74\x75\x72\x65\x73\n"
  }
  [[ "${oldUi}" ]] && {
    perlVar "${oldUiEx[@]}"
    (($(ver "${clientVer}") >= $(ver "1.1.93.896") && $(ver "${clientVer}") <= $(ver "1.2.13.661"))) && printf "\xE2\x9C\x94\x20\x45\x6E\x61\x62\x6C\x65\x64\x20\x6F\x6C\x64\x20\x55\x49\n"
    (($(ver "${clientVer}") > $(ver "1.2.13.661"))) && {
      unset oldUi
      echo -e "\n${yellow}Warning:${clr} Old UI not supported in clients after v1.2.13.661...\n" >&2
    }
  }
  [[ -z "${oldUi+x}" ]] && (($(ver "${clientVer}") >= $(ver "1.1.93.896"))) && {
    perlVar "${newUiEx[@]}"
    (($(ver "${clientVer}") <= $(ver "1.2.13.661"))) && printf "\xE2\x9C\x94\x20\x45\x6E\x61\x62\x6C\x65\x64\x20\x6E\x65\x77\x20\x55\x49\n"
  }
  [[ "${hideNonMusic}" ]] && (($(ver "${clientVer}") >= $(ver "1.1.70.610"))) && {
    perlVar "${podEx[@]}"
    (($(ver "${clientVer}") >= $(ver "1.2.45.451"))) && append_css '\n%s' "${hideSubfeed}"
    printf "\xE2\x9C\x94\x20\x52\x65\x6D\x6F\x76\x65\x64\x20\x6E\x6F\x6E\x2D\x6D\x75\x73\x69\x63\x20\x63\x61\x74\x65\x67\x6F\x72\x69\x65\x73\x20\x6F\x6E\x20\x68\x6F\x6D\x65\x20\x73\x63\x72\x65\x65\x6E\n"
  }
  [[ "${lyricsBg}" ]] && {
    { (($(ver "${clientVer}") >= $(ver "1.2.45.451"))) && append_css '\n%b' "${lyricsBackgroundNew}" ||
      { perlVar "${lyricsBgEx[@]}"; ((patchMatches)); }
    } && {
      printf "\xE2\x9C\x94\x20\x45\x6E\x61\x62\x6C\x65\x64\x20\x62\x6C\x61\x63\x6B\x20\x62\x61\x63\x6B\x67\x72\x6F\x75\x6E\x64\x20\x66\x6F\x72\x20\x6C\x79\x72\x69\x63\x73\n"
    } || {
      echo -e "\n${yellow}Warning:${clr} Black lyrics background is not supported in this version...\n" >&2
    }
  }
  [[ "${blockUpdates}" ]] && {
    perlVar "${updatesEx[@]}"
    ((patchMatches)) && printf "\xE2\x9C\x94\x20\x42\x6C\x6F\x63\x6B\x65\x64\x20\x61\x75\x74\x6F\x6D\x61\x74\x69\x63\x20\x75\x70\x64\x61\x74\x65\x73\n" ||
      echo -e "${yellow}Warning:${clr} Could not confirm automatic updates are blocked." >&2
  }
}

run_finish() {
  local spaTemp
  spaTempDir=$(mktemp -d "${xpuiPath}/.spotx-spa.XXXXXXXX") || {
    uninstall_spotx && \
      echo -e "\n${red}Error:${clr} Failed to create temporary SPA directory. Original client restored.\n" >&2 || \
      echo -e "\n${red}Error:${clr} Failed to create temporary SPA directory or restore client. Backups were preserved.\n" >&2
    exit 1
  }
  spaTemp="${spaTempDir}/xpui.spa"
  printf '\n//# SpotX was here\n' >> "${xpuiJs}" &&
    (cd "${xpuiDir}" && zip -qq -r "${spaTemp}" .) &&
    unzip -tqq "${spaTemp}" &&
    copy_file_mode "${xpuiSpa}" "${spaTemp}" &&
    xpui_remove_dir &&
    mv -f "${spaTemp}" "${xpuiSpa}" || {
    rm -rf "${spaTempDir}" 2>/dev/null
    uninstall_spotx && {
      echo -e "\n${red}Error:${clr} Failed to repackage client." >&2
      echo -e "Original client restored.\n" >&2
    } || {
      echo -e "\n${red}Error:${clr} Failed to repackage or restore client." >&2
      echo -e "Backups were preserved.\n" >&2
    }
    exit 1
  }
  rm -rf "${spaTempDir}" 2>/dev/null
  [[ ! -d "${spaTempDir}" ]] && unset spaTempDir
  unset xpuiTempCreated
  [[ "${platformType}" != Linux ]] || \
    client_backup_record_update "${appPath}" "${appBak}" "${xpuiBak}" || exit 1
  [[ "${stagedInstall}" ]] && {
    protected_commit || {
      echo -e "\n${red}Error:${clr} Failed to install patched client. See the error above.\n" >&2
      exit 1
    }
  }
  [[ "${platformType}" == "macOS" ]] && {
    macos_codesign
    macos_recovery_finish || exit 1
  }
  run_cache_check
  return 0
}

hideDLIcon=' .BKsbV2Xl786X9a09XROH, .GWCBhKJqeZal3n5tCQwl, .pX3IkLhEry0wVfiU, .IOXdOZpz_OhQUj2M3A0e, .H4wKIFS5E53g0kbGgIwJ {display:none}'
hideDLMenu=' :is(.pzkhLqffqF_4hucrVVQA, .egE6UQjF_UUoCzvMxREj, .Y98_oiegQgSpY_o7hoKG, .tT_JypfxNakuY1jHgyBN, .zVA1h9TUy8QQBogj, .l7XabbfpobRNm8SpemYx)[role=menuitemcheckbox] {display:none}'
hideDLQual=' :is(.weV_qxFz4gF5sPotO10y, .BMtRRwqaJD_95vJFMFD0, .eguwzH_QWTBXry7hiNj3, .qV_CxbowaNkMarye, .Z6yfNoSJ6OjiEBGI5Osr, .pbdjJ8dUPVRT6_BleGKi):has([for="desktop.settings.downloadQuality"], select[id="desktop.settings.downloadQuality"]) {display: none}'
hideSubfeed=' .cj6vRk3nFAi80HSVqX91, .c8Z2jJUocJTdV9g741cp, .x_HLN829yDsvJDgl, .g8bL3bGxc63nO5u9gY7g, .w2WpffC3sNc7GAWa4JVW {display:none}'
hideVeryHigh=' #desktop\.settings\.streamingQuality>option:nth-child(5) {display:none}'
lyricsBackgroundNew=' .FUYNhisXTCmbzt9IDxnT,\n .tr8V5eHsUaIkOYVw7eSG,\n .hW9km7ku6_iggdWDR_Lg,\n .lofIAg8Ixko3mfBrbfej,\n .bbJIIopLxggQmv5x,\n .Li269NgzkU2gI4KOP9sM,\n .I2WIloMMjsBeMaIS8H3v,\n .McI3hD7aCfpq015LJa6X,\n .gpDSOimnzH4zTJmE7UR5,\n .dh4zyndPBN0gul_w,\n .zboE1ICtt8SJrJQEVHTf,\n .bqldaBkacR41KxR2Z0jY,\n .bm5I7yGVN8NXt6vH9eiC,\n .DR40wFCkq02MAMDVavbQ {\n \t--lyrics-color-active: #C8C8C8 !important;\n \t--lyrics-color-inactive: #575757 !important;\n \t--lyrics-color-passed: #575757 !important;\n \t--lyrics-color-background: #121212 !important;\n }'
updatesEx=(
'blockUpdates&[\x64\x00](?=\x65\x73\x6B\x74\x6F\x70\x2D\x75\x70)&\x00&g&appBinary&1.1.70.610&9.9.9.9&macOS'
)
freeEx=(
'adsB&/a\Kd(?=s/v1)|/a\Kd(?=s/v2/t)|/a\Kd(?=s/v2/se)&b&gs&appBinary&1.1.59.710&1.2.64.408'
'adsX&/a\Kd(?=s/v1)|/a\Kd(?=s/v2/t)|/a\Kd(?=s/v2/se)&b&gs&xpuiJs&1.1.59.710&1.2.60.564'
'adsX2&}/a\Kd(?=s)&b&gs&xpuiJs&1.2.55.235'
'adsBillboard&.(?=\?\[.{1,6}[a-zA-Z].leaderboard,)&false&&xpuiJs&1.1.59.710&1.2.6.863'
'adConfig&/\Kv2/config&config&gs&xpuiJs&1.2.55.235'
'adsCosmos&(case .:|async enable\(.\)\{)(this.enabled=.+?\(.{1,3},"audio"\),|return this.enabled=...+?\(.{1,3},"audio"\))((;case 4:)?this.subscription=this.audioApi).+?this.onAdMessage\)&$1$3.cosmosConnector.increaseStreamTime(-100000000000)&&xpuiJs&1.1.59.710&1.1.92.647'
'adsEmptyBlock&(?:adsEnabled:!|setAdsEnabled:([\w\$]+)=>\{\1\.adsEnabled=!)\K0&1&&xpuiJs'
'connectOld1& connect-device-list-item--disabled&&&xpuiJs&1.1.70.610&1.1.90.859'
'connectOld2&connect-picker.unavailable-to-control&spotify-connect&&xpuiJs&1.1.70.610&1.1.90.859'
'connectOld3&("button",\{className:.,disabled:)(..)&$1false&&xpuiJs&1.1.70.610&1.1.90.859'
'connectNew&return (..isDisabled)(\?(..createElement|\(.{1,10}\))\(..,)&return false$2&&xpuiJs&1.1.91.824&1.1.92.647'
'crossfadeNativeX&\x48\x8D\x35.{4}\x48\x8D\x0D.{4}\xBA\x13\x00\x00\x00\x41\xB8\x11\x00\x00\x00\x41\xB9\x01\x00\x00\x00\K\xE8.{4}&\xB8\x01\x00\x00\x00&gs&appBinary&1.2.89.539&&&x86_64'
'crossfadeNativeA&\x62\x02\x80\x52\x24\x02\x80\x52\x25\x00\x80\x52\K...[\x94-\x97](?=\xE0[\x0F\x17]\x00\xB9|\x9F\x03\x00\x71\x08\x20\xA0\x52)&\x20\x00\x80\x52&gs&appBinary&1.2.90.443&&macOS&arm64'
'enableImprovedDevicePickerUI1&Enable showing a new and improved device picker UI",default:\K!.(?=})&true&&xpuiJs&1.1.91.824&1.1.92.647'
'esperantoProductState&(this\.(?:productStateApi|_product_state)(?:|_service)=(.))(?=}|(?:,.{1,30})?,this\.productStateApi|,this\._events)&$1,$2.putOverridesValues({pairs:{ads:'\''0'\'',catalogue:'\''premium'\'',type:'\''premium'\'',name:'\''Spotify'\''}})&&xpuiJs'
'hideDlQual&(\(.,..jsxs\)\(.{1,3}|(.\(\).|..)createElement\(.{1,4}),\{(filterMatchQuery|filter:.,title|(variant:"viola",semanticColor:"textSubdued"|..:"span",variant:.{3,6}mesto,color:.{3,6}),htmlFor:"desktop.settings.downloadQuality.+?).{1,6}get\("desktop.settings.downloadQuality.title.+?(children:.{1,2}\(.,.\).+?,|\(.,.\){3,4},|,.\)}},.\(.,.\)\),)&&&xpuiJs&1.1.59.710&1.2.29.605'
'hideUpgradeButton&(return|.=.=>)"free"===(.+?)(return|.=.=>)"premium"===&$1"premium"===$2$3"free"===&g&xpuiJs&1.1.59.710&1.1.92.647'
'hideUpgradeButton2&(?|(===")free(")|(")free("===))&$1premium$2&g&xpuiJs&1.2.55.235'
'hptoEnabled&hptoEnabled:!\K0&1&s&xpuiJs&&1.2.94.583'
'hptoFetch&(fetchAndSetHomeAd:\(0,[\w\$]+\.useMemo\)\(\(\)=>)[\w\$]+\x26\x26[\w\$]+\?\.hpto(?=\?async\(\)=>)&$1false&&xpuiJs&1.3.3.1'
'hptoShown&isHptoShown:!\K0&1&gs&homeHptoJs&1.1.85.884&1.2.20.1218'
'hptoShown2&(ADS_PREMIUM,isPremium:)\w(.*?ADS_HPTO_HIDDEN,isHptoHidden:)\w&$1true$2true&&xpuiJs&1.2.21.1104&1.3.1.234'
'listPlayerNativeX&\xBA\x10\x00\x00\x00\x41\xB8\x12\x00\x00\x00\x45\x31\xC9\K\xE8.{4}(?=\x88(?:\x44\x24|\x45).(?:\x49\x8B[\x3E\x3F]\x48\x8D\x35.{4}\x48\x8D\x0D.{4}\xBA\x10\x00\x00\x00\x41\xB8[\x1F\x31]\x00\x00\x00|\x48\x89|\x4C\x89|\x48\x8B\x45)|\x0F\xB6(?:\xC8\x48\x8D[\x14\x51]|\xF0\x48\x89\xDF)|\x84\xC0\x74)&\xB8\x00\x00\x00\x00&gs&appBinary&1.2.89.539&&&x86_64'
'listPlayerNativeA&\x02\x02\x80\x52\x44\x02\x80\x52\x05\x00\x80\x52\K...[\x94-\x97](?=(?:\xF5\x03\x00\xAA|\xA0[\x43\xC3][\x17\x18]\xB8).{20}\x02\x02\x80\x52(?:\xE4\x03|\x24\x06)\x80\x52\x05\x00\x80\x52|\xE8\x03\x13\xAA\xFD\x7B\x41\xA9|\xF6\x03\x00\xAA\xB8\x03\x17\xF8|\x1F\x00\x00\x71[\x68\xC8\xE8]\x01\x80\x52|\x00..\x34(?:\x88\xAA\x40\xA9|\xE0\x03\x13\xAA)|\xE0\x0F\x01\xB9)&\x00\x00\x80\x52&gs&appBinary&1.2.90.443&&macOS&arm64'
'payloadS&\x3F\x70\x61\x79\x6C\x6F\x61\x64&\x00\x00\x00\x00\x00\x00\x00\x00&gs&appBinary&1.2.53.437&1.2.93.667'
'sGate1&\x80\xBF.\x00\x00\x00\x01(?=\x75\x08\x0F\xB6\x87.\x00\x00\x00\xC3\x80\x7F.\x01\x75\x4B\x48\x83\xBF.\x00\x00\x00\x00\x74\x3C\x53\x48\x8B\x87.\x00\x00\x00\x48\x8B\x8F.\x00\x00\x00\x0F\xB6\xD1\x48\xC1\xE9\x08\x48\x8B\x04\xC8\xC1\xE2\x04\x48\x8B\x04\x10\x48\x8B\x08\x48\x89\xFB\x48\x89\xC7\xFF\x91..\x00\x00\x48\x89\xDF\x89\xC1\xB0\x01\x84\xC9\x5B\x75\x04\x0F\xB6\x47.\xC3\x31\xC0\xC3)&\xEB\x60\x0F\x1F\x44\x00\x00&s&appBinary&1.2.89.539&&Linux&x86_64&1'
'sGate2&\x80\xBF.\x00\x00\x00\x01(?=\x75\x08\x0F\xB6\x87.\x00\x00\x00\xC3\x80\x7F.\x01\x75\x56\x48\x83\xBF.\x00\x00\x00\x00\x74\x47\x55\x48\x89\xE5\x53\x50\x48\x8B\x87.\x00\x00\x00\x48\x8B\x8F.\x00\x00\x00\x0F\xB6\xD1\x48\xC1\xE9\x08\x48\x8B\x04\xC8\xC1\xE2\x04\x48\x8B\x04\x10\x48\x8B\x08\x48\x89\xFB\x48\x89\xC7\xFF\x91..\x00\x00\x48\x89\xDF\x89\xC1\xB0\x01\x84\xC9\x48\x8D\x64\x24\x08\x5B\x5D\x75\x04\x0F\xB6\x47.\xC3\x31\xC0\xC3)&\xEB\x6B\x0F\x1F\x44\x00\x00&s&appBinary&1.2.87.415&&macOS&x86_64&1'
'sGate3&\x08..\x39\x1F\x05\x00\x71(?=\x81\x00\x00\x54\x08..\x39\x00\x01\x00\x12\xC0\x03\x5F\xD6\x08..\x39\x1F\x05\x00\x71(?:\x61\x03\x00\x54.{104}|\x41\x03\x00\x54.{100})\xE0\x03\x00\x12\xC0\x03\x5F\xD6)&\x00\x00\x80\x52\xC0\x03\x5F\xD6&s&appBinary&1.2.80.358&&macOS&arm64&1'
'stateS1&\x69\x6E\x69\x74\x69\x61\x6C\x5F(?=\x48)&\x00\x00\x00\x00\x00\x00\x00\x00&s&appBinary&1.2.53.437&1.2.55.235&macOS'
'stateS2&\x69\x6E\x69\x74\x69\x61\x6C\x5F(?=\x48)&\x00\x00\x00\x00\x00\x00\x00\x00&s&appBinary&1.2.53.437&1.2.84.476&Linux'
'stateS3&[\x00\x0A\x1A]\K\x69\x6E\x69\x74\x69\x61\x6C\x5F(?=\x73\x74\x61\x74\x65\x00)&\x00\x00\x00\x00\x00\x00\x00\x00&s&appBinary&1.2.55.235&&macOS'
'stateS4&[\x00\x0A\x1A]\K\x69\x6E\x69\x74\x69\x61\x6C\x5F(?=\x73\x74\x61\x74\x65\x00)&\x00\x00\x00\x00\x00\x00\x00\x00&s&appBinary&1.2.86.502&&Linux'
)
devEx=(
'dev1&(?:\xBE\x48\x26\x2A\x00.{20,40}?|[\x00\xFF][\x00\xFF]\x48\xB8\x65\x76\x65\x6C.{4}\x48.{36,50}?)\K(?<!\xE8)\xE8.{4}(?=(?:\x89[\xC0-\xC7].{20,100}\x83[\xE0-\xE7]\x02|\x41\x89[\xC0-\xC7].{20,100}\x41\x83[\xE0-\xE7]\x02))&\xB8\x03\x00\x00\x00&gs&appBinary&1.1.84.716&1.3.11.9999&&x86_64&1'
'dev1B&(?:\x41\xB4\x01)?\xEB\x02\x31\xC0\K\x41\x83([\xE0-\xE7])\x02\x41\xD1([\xE8-\xEF])(?=\x41\x08([\xC0-\xC7])\x41\x0F\xB6(?|([\xF8-\xFF])\x83\xE7\x01|([\xE8-\xEF])\x89\xEF\xE8.{4}\x89\xAC\x24.{4}\x40\x80\xFD\x01))(?(?{my $r=ord($1)%8; $r==ord($2)%8 and $r==ord($3)%8 and $r==ord($4)%8})|(?!))&"\x41" . chr(0xB8 + ord($1)%8) . "\x01\x00\x00\x00\x90"&es&appBinary&1.3.12.2781&&&x86_64&1'
'dev2&\xF8\xFF[\x37\x77\xB7\xF7][\x06-\x0F\x10-\x19]\x39\xFF.[\x00-\x04]\xB9\xE1[\x03\x43\x83\xC3][\x06-\x0F\x10-\x19]\x91\xE2.[\x02-\x0F\x13]\x91.{0,4}\K...[\x94\x97](?=[\xF0-\xFF]\x03)&\x60\x00\x80\xD2&s&appBinary&1.1.84.716&1.3.11.2657&macOS&arm64&1'
'dev2B&([\xE0-\xFE].[\x40-\x7F]\xB9)(..[\x80-\xFF]\x35)\x00\x00\x80\x52\K(.[\x00-\x03]\x1F\x12)(?=([\x01-\x1E]\x04[\x41-\x5E]\x2A)([\x00\x20\x40\x60\x80\xA0\xC0\xE0][\x00-\x03]\x00\x12)...[\x94-\x97](..[\x00-\x07]\x36))(?(?{my $r=ord($4)%32; ord(substr($1,1))%4==3 and ord($1)%32==ord($2)%32 and ord($3)%32==ord(substr($4,2))%32 and $r==(unpack("v",$5)>>5)%32 and $r==ord($6)%32})|(?!))&pack("V",0x52800040+ord($3)%32)&es&appBinary&1.3.12.2781&&macOS&arm64&1'
'devDebug&(return ).{1,3}(\?(?:.{1,4}createElement|\(.{1,7}.jsxs\)))(\(.{3,7}\{displayText:"Debug Tools"(?:,children.{3,8}jsx\)|},.\.createElement))(\(.{4,6}role.*?Debug Window".*?\))(.*?Locales.{3,8})(:null)&$1true$2$4$6&&xpuiJs&1.1.92.644&1.2.59.518'
'enableDebugTools&debug tools and features for employees",default:\K!1&true&s&xpuiJs&1.2.60.564'
)
oldUiEx=(
'disableYLXSidebar&Enable Your Library X view of the left sidebar",default:\K!.(?=})&false&s&xpuiJs&1.1.93.896&1.2.13.661'
'disableRightSidebar&Enable the view on the right sidebar",default:\K!.(?=})&false&s&xpuiJs&1.1.93.896&1.2.13.661'
)
newUiEx=(
'enableNavAltExperiment&Enable the new home structure and navigation",values:.,default:\K..DISABLED&true&&xpuiJs&1.1.94.864&1.1.96.785'
'enableNavAltExperiment2&Enable the new home structure and navigation",values:.,default:.\K.DISABLED&.ENABLED_CENTER&&xpuiJs&1.1.97.956&1.2.2.582'
'enablePanelSizeCoordination&Enable Panel Size Coordination between the left sidebar, the main view and the right sidebar",default:\K!.(?=})&true&s&xpuiJs&1.2.7.1264&1.2.50.335'
'enableRightSidebar&Enable the view on the right sidebar",default:\K!1&true&s&xpuiJs&1.1.98.683&1.2.93.667'
'enableRightSidebarLyrics&Show lyrics in the right sidebar",default:\K!1&true&s&xpuiJs&1.2.0.1165&1.2.94.583'
'enableYLXSidebar&Enable Your Library X view of the left sidebar",default:\K!1&true&s&xpuiJs&1.1.97.962&1.2.13.661'
)
podEx=(
'hidePodcasts&withQueryParameters\(.\)\{return this.queryParameters=.,this}&withQueryParameters(e){return this.queryParameters=(e.types?{...e, types: e.types.split(",").filter(_ => !["episode","show"].includes(_)).join(",")}:e),this}&&xpuiJs&1.1.70.610&1.1.85.895'
'hidePodcasts2&(case 6:|const .=await .\([^\)]*\);)((return .\.abrupt\(\"|return[ \"],?)(null!=n\x26\x26|return\",)?(.)(\);case 9|\??.errors\?.*?Promise.reject.+?errors\)+:.))&$1$5?.data?.home?.sectionContainer?.sections?.items?.forEach(x => x?.sectionItems?.items \x26\x26 (x.sectionItems.items = x.sectionItems.items.filter(i => !['\''Podcast'\'','\''Audiobook'\'','\''Episode'\''].includes(i?.content?.data?.__typename))));$2&&xpuiJs&1.1.86.857&1.2.85.519'
'hidePodcasts3&(try\{let (.)=await [^\(]+\([^\)]*\);)(if\(.\?\.errors\)return[\s\S]+?Promise\.reject\(.\?\.errors\);return .\}catch\(.\))&$1$2?.data?.home?.sectionContainer?.sections?.items?.forEach(x => x?.sectionItems?.items \x26\x26 (x.sectionItems.items = x.sectionItems.items.filter(i => !['\''Podcast'\'','\''Audiobook'\'','\''Episode'\''].includes(i?.content?.data?.__typename))));$3&&xpuiJs&1.2.86.502'
)
lyricsBgEx=(
'lyricsBackground1&--lyrics-color-inactive":\K(.).inactive&$1.background&&xpuiJs&1.2.0.1165&1.2.44.405'
'lyricsBackground2&--lyrics-color-background":\K(.).background&$1.inactive&&xpuiJs&1.2.0.1165&1.2.44.405'
'lyricsBackground3&--lyrics-color-inactive":\K(.\.colors).text&$1.background&&xpuiJs&1.2.0.1165&1.2.44.405'
'lyricsBackground4&--lyrics-color-background":\K(.\.colors).background&$1.text&&xpuiJs&1.2.0.1165&1.2.44.405'
)
aoEx=(
'aboutSpotX&((..createElement|children:\(.{1,7}\))\(.{1,7},\{source:).{1,7}get\("about.copyright",.\),paragraphClassName:("[^"]+"|.)(?=\}\))&$1"<h3>About SpotX / SpotX-Bash</h3><br><details><summary><svg xmlns='\''http://www.w3.org/2000/svg'\'' width='\''20'\'' height='\''20'\'' viewBox='\''0 0 24 24'\''><path d='\''M12 0c-6.626 0-12 5.373-12 12 0 5.302 3.438 9.8 8.207 11.387.599.111.793-.261.793-.577v-2.234c-3.338.726-4.033-1.416-4.033-1.416-.546-1.387-1.333-1.756-1.333-1.756-1.089-.745.083-.729.083-.729 1.205.084 1.839 1.237 1.839 1.237 1.07 1.834 2.807 1.304 3.492.997.107-.775.418-1.305.762-1.604-2.665-.305-5.467-1.334-5.467-5.931 0-1.311.469-2.381 1.236-3.221-.124-.303-.535-1.524.117-3.176 0 0 1.008-.322 3.301 1.23.957-.266 1.983-.399 3.003-.404 1.02.005 2.047.138 3.006.404 2.291-1.552 3.297-1.23 3.297-1.23.653 1.653.242 2.874.118 3.176.77.84 1.235 1.911 1.235 3.221 0 4.609-2.807 5.624-5.479 5.921.43.372.823 1.102.823 2.222v3.293c0 .319.192.694.801.576 4.765-1.589 8.199-6.086 8.199-11.386 0-6.627-5.373-12-12-12z'\'' fill='\''#fff'\''/></svg> Github</summary><a href='\''https://github.com/SpotX-Official/SpotX'\''>SpotX \(Windows\)</a><br><a href='\''https://github.com/SpotX-Official/SpotX-Bash'\''>SpotX-Bash \(Linux/macOS\)</a><br><br/></details><details><summary><svg xmlns='\''http://www.w3.org/2000/svg'\'' width='\''20'\'' height='\''20'\'' viewBox='\''0 0 24 24'\''><path id='\''telegram-1'\'' d='\''M18.384,22.779c0.322,0.228 0.737,0.285 1.107,0.145c0.37,-0.141 0.642,-0.457 0.724,-0.84c0.869,-4.084 2.977,-14.421 3.768,-18.136c0.06,-0.28 -0.04,-0.571 -0.26,-0.758c-0.22,-0.187 -0.525,-0.241 -0.797,-0.14c-4.193,1.552 -17.106,6.397 -22.384,8.35c-0.335,0.124 -0.553,0.446 -0.542,0.799c0.012,0.354 0.25,0.661 0.593,0.764c2.367,0.708 5.474,1.693 5.474,1.693c0,0 1.452,4.385 2.209,6.615c0.095,0.28 0.314,0.5 0.603,0.576c0.288,0.075 0.596,-0.004 0.811,-0.207c1.216,-1.148 3.096,-2.923 3.096,-2.923c0,0 3.572,2.619 5.598,4.062Zm-11.01,-8.677l1.679,5.538l0.373,-3.507c0,0 6.487,-5.851 10.185,-9.186c0.108,-0.098 0.123,-0.262 0.033,-0.377c-0.089,-0.115 -0.253,-0.142 -0.376,-0.064c-4.286,2.737 -11.894,7.596 -11.894,7.596Z'\'' fill='\''#fff'\''/></svg> Telegram</summary><a href='\''https://t.me/spotify_windows_mod'\''>SpotX Channel</a><br><a href='\''https://t.me/SpotxCommunity'\''>SpotX Community</a><br><br/></details><details><summary><svg xmlns='\''http://www.w3.org/2000/svg'\'' width='\''20'\'' height='\''20'\'' viewBox='\''0 0 24 24'\''><path d='\''M12 2c5.514 0 10 4.486 10 10s-4.486 10-10 10-10-4.486-10-10 4.486-10 10-10zm0-2c-6.627 0-12 5.373-12 12s5.373 12 12 12 12-5.373 12-12-5.373-12-12-12zm1.25 17c0 .69-.559 1.25-1.25 1.25-.689 0-1.25-.56-1.25-1.25s.561-1.25 1.25-1.25c.691 0 1.25.56 1.25 1.25zm1.393-9.998c-.608-.616-1.515-.955-2.551-.955-2.18 0-3.59 1.55-3.59 3.95h2.011c0-1.486.829-2.013 1.538-2.013.634 0 1.307.421 1.364 1.226.062.847-.39 1.277-.962 1.821-1.412 1.343-1.438 1.993-1.432 3.468h2.005c-.013-.664.03-1.203.935-2.178.677-.73 1.519-1.638 1.536-3.022.011-.924-.284-1.719-.854-2.297z'\'' fill='\''#fff'\''/></svg> FAQ</summary><a href='\''https://te.legra.ph/SpotX-FAQ-09-19'\''>Windows</a><br><a href='\''https://github.com/SpotX-Official/SpotX-Bash/wiki/SpotX%E2%80%90Bash-FAQ'\''>Linux/macOS</a></details><br><h4>DISCLAIMER</h4>SpotX is a modified version of the official Spotify\x26reg; client, provided \x26quot;as is\x26quot; for the purpose of evaluation at user'\''s own risk. Source code for SpotX is available separately and free of charge under open source software license agreements. SpotX is not affiliated with Spotify\x26reg;, Spotify AB or Spotify Group.<br><br>Spotify\x26reg; is a registered trademark of Spotify Group."&&xpuiDesktopModalsJs&1.1.79.763'
'allowSwitchingBetweenHomeAdsAndHpto&opposed to only showing the legacy HPTO format.",default:\K!.(?=})&false&s&xpuiJs&1.2.34.783&1.2.94.583'
'betamaxFilterNegativeDuration&for duration that is negative",default:\K!.(?=})&false&s&xpuiJs&1.1.59.001&1.2.93.667'
'bGabo&\x00\K\x67(?=\x61\x62\x6F\x2D\x72\x65\x63\x65\x69\x76\x65\x72\x2D\x73\x65\x72\x76\x69\x63\x65\x2F\x70)&\x00&g&appBinary&1.1.84.716'
'bLogic&\x00\K\x61(?=\x64\x2D\x6C\x6F\x67\x69\x63\x2F\x73)&\x00&&appBinary&1.1.70.610&1.2.28.581'
'bSlot&\x00\K\x73(?=\x6C\x6F\x74\x73\x00)&\x00&g&appBinary&1.1.70.610'
'disablePremiumOnlyModal&Disable the Premium Only Modal",default:\K!.(?=})&true&s&xpuiJs&1.2.39.578&1.2.95.453'
'embeddedAdImpressionDoesNotIgnoreVisilibility&If enabled, we do consider percent visibility when logging the display ad impression.{0,49}",default:\K!.(?=})&false&s&xpuiJs&1.2.78.397&1.2.84.477'
'enable_ad_feedback_home_free&Kill switch for ad feedback on home ad format for free users",default:\K!.(?=})&false&s&xpuiJs&1.2.93.656'
'enable_ad_feedback_home_premium&Kill switch for ad feedback on home ad format for premium users",default:\K!.(?=})&false&s&xpuiJs&1.2.93.656'
'enable_ad_feedback_milestone_3&Enable ad feedback milestone 3 feature",default:\K!.(?=})&false&s&xpuiJs&1.2.93.656'
'enableAgeAssuranceComments&Enables the age assurance gating for comments feature",default:\K!.(?=})&false&s&xpuiJs&1.2.78.397'
'enableAgeAssuranceFriendActivity&Enables the age assurance gating for friend activity feed",default:\K!.(?=})&false&s&xpuiJs&1.2.78.397'
'enableAgeAssuranceProfileMenu&Enables the age assurance entry point in the profile menu .{0,43}",default:\K!.(?=})&false&s&xpuiJs&1.2.78.397'
'enableAgeAssuranceSettings&Enables the age assurance section in account settings",default:\K!.(?=})&false&s&xpuiJs&1.2.78.397'
'enableCanvasAds&Enable Canvas for ads",default:\K!.(?=})&false&s&xpuiJs&1.2.52.442&1.2.92.148'
'enableConnectedStateObserver&observer that logs errors related to connected state and ad info",default:\K!.(?=})&false&s&xpuiJs&1.2.53.437'
'enableCulturalMoments&Cultural Moment pagess",default:\K!.(?=})&false&s&xpuiJs&1.2.7.1264&1.2.50.335'
'enableDesktopMusicLeavebehinds&Enable music leavebehinds on eligible playlists for desktop",default:\K!.(?=})&false&s&xpuiJs&1.2.10.751&1.2.93.667'
'enableDsaAds&Enable showing DSA .Digital Services Act. context menu and modal for ads",default:\K!.(?=})&false&s&xpuiJs&1.2.20.1210&1.2.52.442'
'enableDSASetting&Enable DSA .Digital Service Act. features for desktop and web",default:\K!.(?=})&false&s&xpuiJs&1.2.20.1210'
'enableEnhancedAdsClientDeconfliction&Enable refactored version of ads orchestrator middleware",default:\K!.(?=})&false&s&xpuiJs&1.2.57.460&1.2.61.443'
'enableEmbeddedAdsCarousel&embedded ads carousel for the NPV",default:\K!.(?=})&false&s&xpuiJs&1.2.73.451'
'enableEmbeddedAdsFetchingOverCanvas&embedded ads fetching when canvas track is playing. Defaults to true since this is currently existing behavior",default:\K!.(?=})&false&s&xpuiJs&1.2.72.435&1.2.77.358'
'enableEmbeddedAdHtmlDisplay&Enable HTML display ads in the embedded NPV",default:\K!.(?=})&false&s&xpuiJs&1.2.94.0'
'enableEmbeddedAdVisibilityLogging&When enabled, enhanced visibility logs will be sent for embedded ads",default:\K!.(?=})&false&s&xpuiJs&1.2.64.407&1.2.77.358'
'enableEmbeddedNpvAds&Enable embedded display ads on NPV",default:\K!.(?=})&false&s&xpuiJs&1.2.57.460&1.2.77.358'
'enableEsperantoMigration&Enable esperanto Migration for (HPTO\s)?Ad Formats?",default:\K!.(?=})&false&s&xpuiJs&1.2.6.861&1.2.50.335'
'enableEsperantoMigrationLeaderboard&Enable esperanto Migration for Leaderboard Ad Format",default:\K!.(?=})&false&s&xpuiJs&1.2.32.985&1.2.91.9999'
'enableFraudLoadSignals&Enable user fraud signals emitted on page load",default:\K!.(?=})&false&s&xpuiJs&1.2.22.975&1.2.62.580'
'enableHomeAds&Enable Fist Impression Takeover ads on Home Page",default:\K!.(?=})&false&s&xpuiJs&1.2.31.1205&1.2.84.477'
'enableHomeAdStaticBanner&Enables temporary home banner, static version",default:\K!.(?=})&false&s&xpuiJs&1.2.25.1009&1.2.53.440'
'enableHpto&Hpto announcements on Home",default:\K!.(?=})&false&s&xpuiJs&1.2.65.255&1.2.94.583'
'enableHptoHarmonyVideoPlayer&Harmony-based video player for HPTO home video ads. replacing the Betamax player",default:\K!.(?=})&false&s&xpuiJs&1.2.96.200'
'enableHptoLayoutRewrite&Enable the new HomeAdCard flexbox layout rewrite",default:\K!.(?=})&false&s&xpuiJs&1.2.92.0'
'enableHptoLocationRefactor&Enable new permanent location for HPTO iframe to HptoHtml.js",default:\K!.(?=})&false&s&xpuiJs&1.2.1.958&1.2.20.1218'
'enableImageOptimizationSentrySpanMeasurement&Sentry image resource span attributes for image optimization rollout measurement",default:\K!.(?=})&false&s&xpuiJs&1.2.94.0'
'enableInAppMessaging&Enables quicksilver in-app messaging modal",default:\K!.(?=})&false&s&xpuiJs&1.1.70.610'
'enableInteractionLogger&Enables the old interaction logger",default:\K!.(?=})&false&s&xpuiJs&1.2.41.434&1.2.64.408'
'enableLeaderboardEmptySlotHandling&Config for clearing the current leaderboard ad and hiding the leaderboard container when the ad slot returns an empty response",default:\K!.(?=})&true&s&xpuiJs&1.2.95.200&1.2.97.270'
'enableLeavebehindsMockData&Use the mock endpoint to fetch Leavebehinds from AP4P",default:\K!.(?=})&false&s&xpuiJs&1.2.30.1135'
'enableNewAdsNpv&Enable showing new ads NPV",default:\K!.(?=})&false&s&xpuiJs&1.2.18.997&1.2.50.335'
'enableNewAdsNpvCanvasAds&Enable Canvas ads for new ads NPV",default:\K!.(?=})&false&s&xpuiJs&1.2.28.581&1.2.51.345'
'enableNewAdsNpvColorExtraction&Enable CTA card color extraction for new ads NPV",default:\K!.(?=})&false&s&xpuiJs&1.2.18.997&1.2.50.335'
'enableNewAdsNpvNewVideoTakeoverSlot&position redesigned new ads NPV VideoTakeover above all areas except RightSidebar and NPB ",default:\K!.(?=})&false&s&xpuiJs&1.2.22.975&1.2.50.335'
'enableNewAdsNpvVideoTakeover&Enable redesigned VideoTakeover for new ads NPV",default:\K!.(?=})&false&s&xpuiJs&1.2.18.997&1.2.50.335'
'enableNonUserTriggeredPopovers&Enables programmatically triggered popovers",default:\K!.(?=})&false&s&xpuiJs&1.2.23.1114'
'enablePickAndShuffle&pick and shuffle",default:\K!.(?=})&false&s&xpuiJs&1.1.85.884&1.2.42.290'
'enablePipImpressionLogging&Enables impression logging for PiP",default:\K!.(?=})&false&s&xpuiJs&1.2.32.985&1.2.78.418'
'enablePodcastSponsoredContent&Enable sponsored content information for podcasts",default:\K!.(?=})&false&s&xpuiJs&1.2.30.1135&1.2.50.335'
'enablePromotions&Enables promotions on home",default:\K!.(?=})&false&s&xpuiJs&1.2.38.720&1.2.45.454'
'enableSaxLeaderboardAds&Enable SAX Leaderboard Ad Format",default:\K!.(?=})&false&s&xpuiJs&1.2.62.575&1.2.82.428'
'enableSentryReactRouterV6Routing&Sentry React Router v6 route instrumentation for Web Player SPA transactions",default:\K!.(?=})&false&s&xpuiJs&1.2.94.0'
'enableShowLeavebehindConsolidation&Enable show leavebehinds consolidated experience",default:\K!.(?=})&false&s&xpuiJs&1.2.23.1114&1.2.93.667'
'enableSidekickFeedbackBanner&Show the feedback banner in the Sidekick chat",default:\K!.(?=})&false&s&xpuiJs&1.2.96.200'
'enableSponsoredBy&Shows the sponsor name in the podcast creator sponsorship tagline",default:\K!.(?=})&false&s&xpuiJs&1.3.8.614'
'enableSponsoredPlaylistEsperantoMigration&Enable esperanto Migration for Sponsored Playlist Ad Formats",default:\K!.(?=})&false&s&xpuiJs&1.2.32.985&1.2.50.335'
'enableSponsoredPlaylistHorizontalVideo&horizontal video layout for sponsored playlist headers on desktop",default:\K!.(?=})&false&s&xpuiJs&1.2.95.200&1.3.11.2657'
'enableSurveyAds&Enable Spotify Brand Lift .SBL. Surveys in the NPV",default:\K!.(?=})&false&s&xpuiJs&1.2.43.420&1.2.63.394'
'enableUnderAgeBlockingModal&Enables the underage blocking modal for accounts in blocked/pending disabled state",default:\K!.(?=})&false&s&xpuiJs&1.2.78.397'
'enableUserFraudCanvas&Enable user fraud Canvas Fingerprinting",default:\K!.(?=})&false&s&xpuiJs&1.2.13.656&1.2.63.394'
'enableUserFraudCspViolation&Enable CSP violation detection",default:\K!.(?=})&false&s&xpuiJs&1.2.17.832&1.2.62.580'
'enableUserFraudSignals&Enable user fraud signals",default:\K!.(?=})&false&s&xpuiJs&1.2.10.751&1.2.62.580'
'enableUserFraudVerification&Enable user fraud verification",default:\K!.(?=})&false&s&xpuiJs&1.2.3.1107&1.2.62.580'
'enableUserFraudVerificationRequest&Enable the IAV component make api requests",default:\K!.(?=})&false&s&xpuiJs&1.2.5.954&1.2.62.580'
'enableVideoAdTerminatedEvent&Fire terminated events for non-complete video ad endings on desktop",default:\K!.(?=})&false&s&xpuiJs&1.2.98.250&1.3.3.264'
'enableYourListeningUpsell&Enable Your Listening Upsell Banner for free . unauth users",default:\K!.(?=})&false&s&xpuiJs&1.2.25.1009&1.2.63.394'
'hideUpgradeCTA&Hide the Upgrade CTA button on the Top Bar",default:\K!.(?=})&true&s&xpuiJs&1.2.26.1180'
'homeV2Fix1&("HomeResponsePayload"[\s\S]{0,500}?)0\s*===\s*([A-Za-z_\$][\w\$]*)\.sectionContainer\.sections\.totalCount\s*\|\|\s*0\s*===\s*\2\.sectionContainer\.sections\.items\.length&$1!Array.isArray(null==$2||null==$2.sectionContainer||null==$2.sectionContainer.sections?void 0:$2.sectionContainer.sections.items)||0===$2.sectionContainer.sections.items.length&&homeV2Js&1.1.92.0&1.2.44.9999'
'leavebehinds&\/(?:leavebehinds\/mock|leavebehinds|mock|sponsoredplaylist)\/&/localhost/&g&xpuiJs&1.2.55.235'
'logSentry&(this\.getStackTop\(\)\.client=.)&return;$1&&vendorXpuiJs&1.1.70.610&1.2.29.605'
'logSentry2&sentry\.io&localhost.io&&xpuiJs&1.1.70.610'
'lUnsupported&((?:\(?await )?.\.build.{20,60}encodeURIComponent.{20,140}"\/track\/\{trackId\}.+?)(.send)&$1.withHeaders([{key:"spotify-app-version",value:"1.2.45.454"}])$2&s&xpuiJs&1.1.70.610&1.2.45.451'
'logV3&sp://logging/v3/\w+&&g&xpuiJs&1.1.70.610'
're1&\xE8...[\xFE\xFF]\x4D\x8B.{1,2}\x4D\x85.\x75[\xA0-\xAF](?:\x48\x8D.{9,10}|\x48\x8D\x35.{4}\x48\x89\xE7)\K\xE8...[\xFE\xFF](?=[\x40-\x4F][\x80-\x8F])&\x0F\x1F\x44\x00\x00&gs&appBinary&1.2.29.605&&Linux&x86_64&2'
're2&\x24\x24\x4D\x85\xE4\x75\xA9\x48\x8D\x35...\x01\x48\x8D\xBD.[\xFD-\xFF]\xFF\xFF\K\xE8....&\x0F\x1F\x44\x00\x00&gs&appBinary&1.2.29.605&&macOS&x86_64&2'
're3&[\x10-\x1F]\x01\x00\x39.{0,4}\xE0\x03[\x10-\x1F]\xAA...[\x90-\x9F].[\x02\x03]\x40\xF9[\x70-\x7F]\xFD\xFF\xB5..\x00.\x21..\x91\xE0.[\x00-\x0F]\x91\K....(?=[\xF0-\xFF][\x00-\x0F]....\x00)&\x1F\x20\x03\xD5&gs&appBinary&1.2.29.605&&macOS&arm64&2'
'searchFixLegacy&(typeName])&$1 || []&s&xpuiRoutesSearchJs&1.1.85.884&1.2.45.451'
'searchFix1&(typeName])&$1 || []&s&xpuiJs&1.2.45.454&1.2.57.463'
'slotMid&\x70\x6F\x64\x63\x61\x73\x74\K\x2D\x6D\x69&\x20\x6D\x69&g&appBinary&1.0.29.605&1.0.29.605&macOS'
'slotPost&\x70\x6F\x64\x63\x61\x73\x74\K\x2D\x70\x6F&\x20\x70\x6F&g&appBinary&1.0.29.605&1.0.29.605&macOS'
'slotPre&\x2D(?=\x70\x72\x65\x72\x6F\x6C\x6C)&\x20&g&appBinary&1.0.29.605&1.0.29.605&macOS'
'sponsors1&ht.{14}\...\..{7}\....\/.{8}ap4p\/&&g&xpuiJs&1.1.70.610&1.2.52.442'
'sponsors2&ht.{14}\...\..{7}\....\/s.{15}t\/v.\/&&g&xpuiJs&1.1.70.610&1.2.60.564'
'sponsors3&allSponsorships&&g&xpuiJs&1.1.59.710&1.3.4.9999'
'sponsors4&\/\K.{7}-ap4p&&g&xpuiJs&1.2.53.437'
'ucsC&\x00\K\x68(?=.{30}\x2F\x75\x73\x65\x72\x2D)&\x00&s&appBinary&1.2.55.235&1.3.8.9999'
'ucsC2&\x00\K\x68(?=\x74\x74\x70\x73\x3A\x2F\x2F[\x30-\x39\x61-\x7A\x2D\x2E]+\x2E\x73\x70\x6F\x74\x69\x66\x79\x2E\x63\x6F\x6D(?:\x3A[\x30-\x39]{1,5})?\x2F(?:\x6E\x65\x62\x75\x6C\x61\x2F\x76[\x30-\x39]+\x2F\x63\x6F\x6E\x66\x69\x67\x75\x72\x61\x74\x69\x6F\x6E\x2F\x61\x74\x74\x72\x69\x62\x75\x74\x65\x73|\x72\x65\x6D\x6F\x74\x65\x2D\x63\x6F\x6E\x66\x69\x67\x2D\x72\x65\x73\x6F\x6C\x76\x65\x72\x2F\x76[\x30-\x39]+\x2F\x63\x6F\x6E\x66\x69\x67\x75\x72\x61\x74\x69\x6F\x6E)\x2F?(?:\x3F[^\x00]*)?\x00)&\x00&g&appBinary&1.3.9.2000&&macOS&&2'
'useAdsSurfaceStateForAdOrchestration&Use ads-owned NPV and cinema surface state for ad orchestration",default:\K!.(?=})&false&s&xpuiJs&1.2.96.200&1.3.1.234'
'webgateGabo&\@webgate\/(gabo)&"@" . $1&ge&vendorXpuiJs&1.1.70.610'
'webgateRemote&\@webgate\/(remote)&"@" . $1&ge&vendorXpuiJs&1.1.70.610'
)
expEx=(
'enableAddPlaylistToPlaylist&support for adding a playlist to another playlist",default:\K!1&true&s&xpuiJs&1.1.98.683&1.2.3.1115'
'enableAiDubbedEpisodesInNpv&showing AI dubbed episodes in NPV",default:\K!.(?=})&true&s&xpuiJs&1.2.28.581&1.2.50.335'
'enableAlbumCoverArtModal&cover art modal on the Album page",default:\K!.(?=})&true&s&xpuiJs&1.2.13.656&1.2.50.335'
'enableAlbumPrerelease&album prerelease pages",default:\K!.(?=})&true&s&xpuiJs&1.2.18.997&1.2.50.335'
'enableAlbumReleaseAnniversaries&balloons on album release date anniversaries",default:\K!1&true&s&xpuiJs&1.1.89.854'
'enableAlignedCuration&Aligned Curation",default:\K!.(?=})&false&s&xpuiJs&1.2.21.1104&1.2.50.335'
'enableAlignedPanelHeaders&aligned panel headers",default:\K!1&true&s&xpuiJs&1.2.57.460&1.2.62.580'
'enableAnonymousVideoPlayback&anonymous users to play video podcasts",default:\K!1&true&s&xpuiJs&1.2.29.605&1.2.78.418'
'enableArtistBans&feature to ban/unban artists and have the UI reflect it",default:\K!.(?=})&true&s&xpuiJs&1.2.43.420&1.2.50.335'
'enableArtistLikedSongs&Liked Songs section on Artist page",default:\K!1&true&s&xpuiJs&1.1.59.710&1.2.17.834'
'enableAttackOnTitanEasterEgg&Titan Easter egg turning progress bar red when playing official soundtrack",default:\K!.(?=})&true&s&xpuiJs&1.2.6.861&1.2.50.335'
'enableAudiobookPrerelease&audiobook prerelease pages",default:\K!1&true&s&xpuiJs&1.2.33.1039&1.2.47.366'
'enableAudiobooks&Audiobooks feature on ClientX",default:\K!1&true&s&xpuiJs&1.1.74.631&1.2.46.462'
'enableAutoSeekToVideoBufferedStartPosition&avoid initial seek if the initial position is not buffered",default:\K!1&true&s&xpuiJs&1.2.31.1205&1.2.93.667'
'enableBackendSearchHistory&Enable backend search history",default:\K!1&true&s&xpuiJs&1.2.60.564&1.2.85.519'
'enableBanArtistAction&context menu action to ban/unban artists",default:\K!1&true&s&xpuiJs&1.2.28.581&1.2.42.290'
'enableBetamaxSdkSubtitlesDesktopX&rendering subtitles on the betamax SDK on DesktopX",default:\K!.(?=})&true&s&xpuiJs&1.1.70.610'
'enableBillboardEsperantoMigration&esperanto migration for Billboard Ad Format",default:\K!.(?=})&true&s&xpuiJs&1.2.32.985&1.2.52.442'
'enableBLEJamBroadcasting&Jam Broadcasting for Bluetooth",default:\K!1&true&s&xpuiJs&1.2.76.256'
'enableBlockUsers&block users feature in clientX",default:\K!.(?=})&true&s&xpuiJs&1.1.70.610&1.2.50.335'
'enableBrowseViaPathfinder&Fetch Browse data from Pathfinder",default:\K!1&true&s&xpuiJs&1.1.88.595&1.2.24.756'
'enableCanvasContextMenuToggle&Canvas context menu toggle",default:\K!1&true&s&xpuiJs&1.2.96.200&1.3.1.234'
'enableCanvasNpv&short, looping visuals on tracks.",default:..\.\KCONTROL&CANVAS_PLAY_LOOP&s&xpuiJs&1.2.33.1039&1.2.62.580'
'enableCarouselsOnHome&Use carousels on Home",default:\K!1&true&s&xpuiJs&1.1.93.896&1.2.25.1011'
'enableCenteredLayout&Enable centered layout",default:\K!.(?=})&true&s&xpuiJs&1.2.39.578&1.2.50.335'
'enableChapteredMusicExperience&client support for the chaptered music content experience",default:\K!1&true&s&xpuiJs&1.2.96.200'
'enableClearAllDownloads&option in settings to clear all downloads",default:\K!1&true&s&xpuiJs&1.1.92.644&1.1.98.691'
'enableCommentThreadsReactionsForEpisodes&users to react and reply to comments.",default:\K!1&true&s&xpuiJs&1.2.71.421&1.2.81.264'
'enableConcertCampaignPage&concert campaign page",default:\K!1&true&s&xpuiJs&1.2.78.397'
'enableConcertEntityPathfinderDWP&Use pathfinder for the concert entity page on DWP",default:\K!1&true&s&xpuiJs&1.2.25.1009&1.2.33.1039'
'enableConcertGenres&concert genres on the live events feed",default:\K!1&true&s&xpuiJs&1.2.46.462&1.2.58.498'
'enableConcertsCarouselForThisIsPlaylist&Concerts Carousel on This is Playlist",default:\K!1&true&s&xpuiJs&1.2.26.1180&1.2.63.394'
'enableConcertsForThisIsPlaylist&Tour Card on This is Playlist",default:\K!1&true&s&xpuiJs&1.2.11.911&1.2.62.580'
'enableConcertsInSearch&concerts in search",default:\K!1&true&s&xpuiJs&1.2.33.1039&1.2.78.418'
'enableConcertsInterested&Save . Retrieve feature for concerts",default:\K!1&true&s&xpuiJs&1.2.7.1264&1.2.62.580'
'enableConcertsNearYou&Concerts Near You Playlist",default:\K!1&true&s&xpuiJs&1.2.11.911'
'enableConcertsNearYouFeedPromoDWP&Show the promo card for Concerts Near You playlist on Concert Feed",default:\K!1&true&s&xpuiJs&1.2.23.1114&1.2.57.463'
'enableConcertsNotInterested&ser to set not interested on concerts",default:\K!1&true&s&xpuiJs&1.2.53.437'
'enableConcertsTicketPrice&Display ticket price on Event page",default:\K!1&true&s&xpuiJs&1.2.15.826&1.2.62.580'
'enableContextMenuLayoutV2&the Context Menu 2.0 layout",default:\K!1&true&s&xpuiJs&1.2.96.200'
'enableContextMenuShortcuts&inline keyboard shortcuts for common context menu items",default:\K!1&true&s&xpuiJs&1.2.69.448'
'enableContextualTrackBans&ability to ban.hide tracks from eligible contexts",default:\K!1&true&s&xpuiJs&1.2.52.442&1.2.83.461'
'enableCreateButton&create button either in the global navbar or in YLX",values:.{1,3},default:.{1,3}.\KNONE&YOUR_LIBRARY&s&xpuiJs&1.2.57.460&1.2.81.264'
'enableDiscographyShelf&condensed disography shelf on artist pages",default:\K!.(?=})&true&s&xpuiJs&1.1.79.763&1.2.50.335'
'enableDynamicNormalizer&dynamic normalizer.compressor",default:\K!1&true&s&xpuiJs&1.2.14.1141&1.2.60.564'
'enableEightShortcuts&Increase max number of shortcuts on home to 8",default:\K!1&true&s&xpuiJs&1.2.26.1180&1.2.45.454'
'enableEncoreCards&all cards throughout app to be Encore Cards",default:\K!1&true&s&xpuiJs&1.2.21.1104&1.2.33.1042'
'enableEncorePlaybackButtons&Use Encore components in playback control components",default:\K!1&true&s&xpuiJs&1.2.20.1210&1.2.43.420'
'enableEncoreSpotifyMixNonLatin&Spotify Mix non-Latin font support .Arabic, Cyrillic, Greek, Hebrew, Thai.",default:\K!.(?=})&true&s&xpuiJs&1.2.98.250&1.3.10.2586'
'enableEntityHeaderNew&Enable the new entity header design",default:\K!.(?=})&true&s&xpuiJs&1.2.95.200'
'enableEqualizer&audio equalizer for Desktop and Web Player",default:\K!1&true&s&xpuiJs&1.1.88.595'
'enableExcludeTrackFromTasteProfile&option to exclude track from taste profile via context menu",default:\K!1&true&s&xpuiJs&1.2.73.451'
'enableExtraTracklistColumns&extra tracklist columns",default:\K!1&true&s&xpuiJs&1.2.44.405&1.2.71.421'
'enableFC24EasterEgg&EA FC 24 easter egg",default:\K!1&true&s&xpuiJs&1.2.20.1210&1.2.53.440'
'enableForgetDevice&option to Forget Devices",default:\K!1&true&s&xpuiJs&1.2.0.1155&1.2.5.1006'
'enableFullscreenMode&Enable fullscreen mode",default:\K!1&true&s&xpuiJs&1.2.31.1205'
'enableGlobalCreateButton&plus button for creating different types of playlists from global nav bar",default:\K!1&true&s&xpuiJs&1.2.53.437&1.2.56.502'
'enableGlobalNavBar&Show global nav bar with home button, search input and user avatar",default:..\.\KCONTROL&HOME_NEXT_TO_SEARCH&s&xpuiJs&1.2.30.1135&1.2.45.454'
'enableHideListeningActivityFromProfile&hiding another user.s listening activity from their profile menu",default:\K!1&true&s&xpuiJs&1.2.97.250'
'enableHomeCarousels&carousels on home",default:\K!1&true&s&xpuiJs&1.2.44.405&1.2.62.580'
'enableHomePin&pinning of home shelves",default:\K!1&true&s&xpuiJs&1.2.45.451'
'enableIgnoreInRecommendations&Ignore In Recommendations for desktop and web",default:\K!.(?=})&true&s&xpuiJs&1.1.87.612&1.2.50.335'
'enableInlineCuration&new inline playlist curation tools",default:\K!1&true&s&xpuiJs&1.1.70.610&1.2.25.1011'
'enableLikedSongsAsPlaylist&Liked Songs on list platform with playlist uri",default:\K!1&true&s&xpuiJs&1.2.75.499&1.2.93.667'
'enableLikedSongsFilterTags&Show filter tags on the Liked Songs entity view",default:\K!1&true&s&xpuiJs&1.2.32.985'
#'enableLikedSongsListPlatform&Liked Songs on list platform",default:\K!1&true&s&xpuiJs&1.2.41.434'
'enableListPrivateByDefaultSetting&List Private By Default setting in Desktop Social Settings",default:\K!1&true&s&xpuiJs&1.2.78.397'
'enableLiveEventsListView&list view for Live Events feed",default:\K!1&true&s&xpuiJs&1.2.14.1141&1.2.18.999'
'enableLocalConcertsInSearch&local concert recommendations in search",default:\K!1&true&s&xpuiJs&1.2.36.955&1.2.78.418'
'enableLyricsCheck&clients will check whether tracks have lyrics available",default:\K!1&true&s&xpuiJs&1.1.70.610&1.1.93.896'
'enableLyricsMatch&Lyrics match labels in search results",default:\K!.(?=})&true&s&xpuiJs&1.1.87.612&1.2.50.335'
'enableLyricsNew&new fullscreen lyrics page",default:\K!1&true&s&xpuiJs&1.1.84.716&1.1.86.857'
'enableLyricsScrollToCurrentLineButton&scroll to current line button in lyrics",default:\K!1&true&s&xpuiJs&1.2.65.255&1.2.77.144'
'enableMadeForYouEntryPoint&Show "Made For You" entry point in the left sidebar.,default:\K!1&true&s&xpuiJs&1.1.70.610&1.1.95.893'
'enableMarkBookAsFinished&ability to mark a book as finished",default:\K!1&true&s&xpuiJs&1.2.44.405&1.3.4.9999'
'enableMerchHubWrappedTakeover&Route merchhub url to the new genre page for the wrapped takeover",default:\K!1&true&s&xpuiJs&1.2.22.975&1.2.39.578'
'enableMoreLikeThisPlaylist&More Like This playlist for playlists the user cannot edit",default:\K!1&true&s&xpuiJs&1.2.32.985&1.2.73.474'
'enableMusicVideos&available for the current user. Override to true for supported products and markets.",default:\K!1&true&s&xpuiJs&1.2.96.200'
'enableNearbyJams&support for Nearby Jams feature in the Device Picker",default:\K!1&true&s&xpuiJs&1.2.52.442&1.2.97.270'
'enableNewArtistEventsPage&Display the new Artist events page",default:\K!1&true&s&xpuiJs&1.2.18.997&1.2.32.997'
'enableNewConcertFeed&Enables new concert feed experience",default:\K!1&true&s&xpuiJs&1.2.37.701&1.2.50.335'
'enableNewConcertLocationExperience&new concert location experience modal selector.",default:\K!1&true&s&xpuiJs&1.2.34.783&1.2.42.290'
'enableNewEntityHeaders&New Entity Headers",default:\K!1&true&s&xpuiJs&1.2.15.826&1.2.28.0'
'enableNewEpisodes&new episodes view",default:\K!1&true&s&xpuiJs&1.1.84.716&1.2.62.580'
#'enableNewOverlayScrollbars&new overlay scrollbars",default:\K!1&true&s&xpuiJs&1.2.58.492'
'enableNewPodcastTranscripts&showing podcast transcripts on desktop and web player",default:\K!1&true&s&xpuiJs&1.1.84.716&1.2.25.1011'
'enableNewRecentsPage&the new Recents page",default:\K!1&true&s&xpuiJs&1.2.76.256'
'enableNextBestEpisode&next best episode block on the show page",default:\K!1&true&s&xpuiJs&1.1.99.871&1.2.28.581'
'enableNotificationCenter&notification center for desktop . web",default:\K!1&true&s&xpuiJs&1.2.75.499'
'enableNowPlayingBarVideo&showing video in Now Playing Bar when all other video elements are closed",default:\K!1&true&s&xpuiJs&1.2.22.975'
'enableNowPlayingBarVideoSwitch&a switch to toggle video in the Now Playing Bar",default:\K!1&true&s&xpuiJs&1.2.28.581&1.2.29.605'
'enableNPVCredits enableNPVCreditsWithLinkability&credits in the right sidebar",default:\K!.(?=})&true&gs&xpuiJs&1.2.26.1180&1.2.50.335'
'enableNPVideosV2&NPV 2.0 Video experience for testing",default:\K!1&true&s&xpuiJs&1.2.19.937&1.2.96.518'
'enableOtfn&On-The-Fly-Normalization",default:\K!1&true&s&xpuiJs&1.2.31.1205'
'enableOverlaySidebarAnimations&Enable entry and exit animations for the overlay panels .queue, device picker, buddy feed.... in the side bar",default:\K!1&true&s&xpuiJs&1.2.38.720&1.2.45.454'
'enablePeekNpv&the Peek NPV feature",default:\K!1&true&s&xpuiJs&1.2.53.437&1.2.96.518'
'enablePiPMiniPlayer&the PiP Mini Player",default:\K!.(?=})&true&s&xpuiJs&1.2.32.985'
'enablePiPMiniPlayerQueue&PiP Queue behind miniplayer settings",default:\K!1&true&s&xpuiJs&1.2.67.553'
'enablePiPMiniPlayerSettings&PiP settings",default:\K!1&true&s&xpuiJs&1.2.65.255'
'enablePiPMiniPlayerVideo&playback of video inside the PiP Mini Player",default:\K!.(?=})&true&s&xpuiJs&1.2.32.985'
'enablePlaybackBarAnimation&animation of the playback bar",default:\K!1&true&s&xpuiJs&1.2.34.783&1.2.82.428'
'enablePlaylistCreationFlow&new playlist creation flow in Web Player and DesktopX",default:\K!1&true&s&xpuiJs&1.1.70.610&1.1.93.896'
'enablePlaylistPermissionsProd&Playlist Permissions flows for Prod",default:\K!.(?=})&true&s&xpuiJs&1.1.75.572&1.2.50.335'
'enablePlaylistReleaseDateColumn&Enables the release date column in playlist tracklists",default:\K!.(?=})&true&s&xpuiJs&1.2.95.200'
'enablePlaylistToolbarEverywhere&Playlist Toolbar Everywhere",default:\K!.(?=})&true&s&xpuiJs&1.3.9.100&1.3.9.9999'
'enablePlaylistToolbarOnSpotifySets&Move Spotify-made playlist controls into the playlist toolbar",default:\K!.(?=})&true&s&xpuiJs&1.3.10.200'
'enablePlaylistToolbarOnUserPlaylists&threshold-based playlist toolbar composition on user playlists",default:\K!.(?=})&true&s&xpuiJs&1.3.4.100'
'enablePodcastChaptersInNpv&showing podcast chapters in NPV",default:\K!.(?=})&true&s&xpuiJs&1.2.22.975&1.2.50.335'
'enablePodcastChapterPage&the podcast chapter entity page",default:\K!.(?=})&true&s&xpuiJs&1.2.85.504&1.2.93.667'
'enablePodcastDescriptionAutomaticLinkification&Linkifies anything looking like a url in a podcast description.",default:\K!1&true&s&xpuiJs&1.2.19.937'
'enablePremiumUserForMiniPlayer&premium user flag for mini player",default:\K!1&true&s&xpuiJs&1.2.32.985'
'enablePrereleaseRadar&Show a curated list of upcoming albums to a user",default:\K!1&true&s&xpuiJs&1.2.39.578&1.2.45.454'
'enableProfileVisibilityControls&profile visibility controls in the settings . profile page",default:\K!1&true&s&xpuiJs&1.2.74.462&1.2.85.519'
'enableProgressBarEpisodeChapters&pisode chapters markers in the progress bar",default:\K!1&true&s&xpuiJs&1.2.68.525&1.2.74.477'
'enableProgressBarRefactorWithChapters&refactored ProgressBar implementation with chapter support",default:\K!1&true&s&xpuiJs&1.2.74.462&1.2.82.428'
'enableQueueOnRightPanel&Enable Queue on the right panel.",default:\K!.(?=})&true&s&xpuiJs&1.2.26.1180&1.2.61.443'
'enableQueueOnRightPanelAnimations&animations for Queue on the right panel.",default:\K!.(?=})&true&s&xpuiJs&1.2.32.985&1.2.50.335'
'enableReactQueryPersistence&React Query persistence",default:\K!.(?=})&true&s&xpuiJs&1.2.30.1135'
'enableReadAlongTranscripts&read along transcripts in the NPV",default:\K!.(?=})&true&s&xpuiJs&1.2.17.832&1.2.62.580'
'enableRecentlyPlayedShortcut&Show Recently Played shortcut in home view. Also increase max number of shortcuts to 8",default:\K!1&true&s&xpuiJs&1.2.21.1104&1.2.25.1011'
'enableRecentSearchesDropdown&recent searches dropdown in GlobalNavBar",default:\K!1&true&s&xpuiJs&1.2.45.451&1.2.52.442'
'enableRelatedVideos&Related Video section in NPV",default:\K!1&true&s&xpuiJs&1.2.21.1104'
'enableResizableTracklistColumns&resizable tracklist columns",default:\K!1&true&s&xpuiJs&1.2.28.581&1.2.66.447'
'enableRightSidebarArtistEnhanced&Enable Artist about V2 section in NPV",default:\K!.(?=})&true&s&xpuiJs&1.2.16.947&1.2.50.335'
'enableRightSidebarCollapsible&right sidebar to collapse into the right margin",default:\K!1&true&s&xpuiJs&1.2.34.783&1.2.37.701'
'enableRightSidebarCredits&Show credits in the right sidebar",default:\K!1&true&s&xpuiJs&1.2.7.1264&1.2.25.1011'
'enableRightSidebarMerchFallback&Allow merch to fallback to artist level merch if track level does not exist",default:\K!1&true&s&xpuiJs&1.2.5.954&1.2.11.916'
'enableRightSidebarTransitionAnimations&Enable the slide-in.out transition on the right sidebar",default:\K!1&true&s&xpuiJs&1.2.7.1264&1.2.33.1042'
'enableSearchBox&filter playlists when trying to add songs to a playlist using the contextmenu",default:\K!1&true&s&xpuiJs&1.1.86.857&1.1.93.896'
'enableSearchSuggestions&the search suggestions dropdown",default:\K!1&true&s&xpuiJs&1.2.72.435'
'enableSearchV3&new Search experience",default:\K!1&true&s&xpuiJs&1.1.87.612&1.2.34.783'
'enableScrollDrivenAnimations&croll driven animations for cards and shelved",default:\K!1&true&s&xpuiJs&1.2.39.578'
'enableShareActionBarButton&Shows a share button in entity page action bars that opens the share dialog",default:\K!.(?=})&true&s&xpuiJs&1.2.85.504'
'enableShareDialog&the share dialog modal instead of the share submenu",default:\K!.(?=})&true&s&xpuiJs&1.2.85.504&1.2.93.667'
'enableSharingButtonOnMiniPlayer&sharing button on MiniPlayer .this also moves the ... icon close to the title.",default:\K!1&true&s&xpuiJs&1.2.39.578&1.2.43.420'
'enableShortLinks&short links for sharing",default:\K!1&true&s&xpuiJs&1.2.34.783'
'enableShowFollowsSetting&control if followers and following lists are shown on profile",default:\K!.(?=})&true&s&xpuiJs&1.2.1.958&1.2.50.335'
'enableShowRating&new UI for rating books and podcasts",default:\K!1&true&s&xpuiJs&1.2.32.985&1.2.62.580'
'enableShuffleSettings&shuffle settings section in advanced settings",default:\K!1&true&s&xpuiJs&1.2.75.499'
'enableSidebarAnimations&animations on the left and right on the sidebars and makes the right sidebar collapsible",default:\K!1&true&s&xpuiJs&1.2.34.783&1.2.37.701'
'enableSilenceTrimmer&silence trimming in podcasts",default:\K!1&true&s&xpuiJs&1.1.99.871&1.2.93.667'
'enableSkipNextTooltip&tooltip that shows a preview of the next item in queue.",values:.{1,3},default:.{1,4}\KDisabled&Expanded&s&xpuiJs&1.2.65.255&1.2.85.519'
'enableSocialConnectOnDesktop&the Social Connect API that powers group listening sessions for Desktop",values:.{1,3},default:.{1,4}\KDISABLED&ENABLED&s&xpuiJs&1.2.21.1104&1.2.45.454'
'enableSmallerLineHeight&line height 1.5 on the .body ..",default:\K!1&true&s&xpuiJs&1.2.18.997&1.2.23.1125'
'enableSmallPlaybackSpeedIncrements&playback speed range from 0.5-3.5 with every 0.1 increment",default:\K!1&true&s&xpuiJs&1.2.0.1155&1.2.14.1149'
'enableSmartShuffle&Enable Smart Shuffle",default:\K!1&true&s&xpuiJs&1.2.26.1180&1.2.96.518'
'enableStaticImage2Optimizer&static image2 optimizer to optimize image urls",default:\K!.(?=})&true&s&xpuiJs&1.2.20.1210&1.2.78.418'
'enableStrangerThingsEasterEgg&Stranger Things upside down Easter Egg",default:\K!1&true&s&xpuiJs&1.1.91.824'
'enableSubtitlesAutogeneratedLabel&label in the subtitle picker.,default:\K!.(?=})&true&s&xpuiJs&1.1.70.610&1.2.50.335'
'enableSyncingSearchHistoryToBackend&syncing search history to the backend",default:\K!1&true&s&xpuiJs&1.2.75.499&1.2.85.519'
'enableSystemAudioOutputsInDevicePicker&selecting currently connected system audio outputs, such as BT and wired devices, in the device picker",default:\K!1&true&s&xpuiJs&1.2.97.250'
'enableTiltable3DArtwork&tiltable 3D parallax effect on artwork .Cinema Mode and Cover Art Modal.",default:\K!1&true&s&xpuiJs&1.2.76.256&1.3.10.2586'
'enableTogglePlaylistColumns&ability to toggle playlist column visibility",default:\K!1&true&s&xpuiJs&1.2.17.832&1.2.66.447'
'enableTracklistColumnsSorting&column reordering functionality in tracklists",default:\K!1&true&s&xpuiJs&1.2.69.448&1.2.96.518'
'enableTracklistColumnsV2&identity-keyed tracklist columns, layout, and reordering",default:\K!1&true&s&xpuiJs&1.2.97.250'
'enableTranscriptTextSelection&text selection and copy in episode transcripts on desktop",default:\K!.(?=})&true&s&xpuiJs&1.2.95.200&1.3.12.9999'
'enableUserCommentsForEpisodes&user comments for podcast episodes",default:\K!1&true&s&xpuiJs&1.2.49.439'
'enableUserCreatedArtwork&user created artworks for playlists",default:\K!1&true&s&xpuiJs&1.2.34.783&1.2.40.599'
'enableUserProfileEdit&editing of user.s own profile in Web Player and DesktopX",default:\K!1&true&s&xpuiJs&1.1.87.612&1.2.25.1011'
'enableUserVideoSettings&Show video preference settings for users to control video playback types",default:\K!1&true&s&xpuiJs&1.2.86.502&1.2.95.453'
'enableVenuePages&Enables venus pages",default:\K!1&true&s&xpuiJs&1.2.37.701&1.2.74.477'
'enableVideoLabelForSearchResults&video label for search results",default:\K!1&true&s&xpuiJs&1.2.23.1114&1.2.29.605'
'enableVideoPip&desktop picture-in-picture surface using betamax SDK.",default:\K!1&true&s&xpuiJs&1.2.13.656'
'enableVideoSearch&Also requires music videos to be enabled for the user.",default:\K!.(?=})&true&s&xpuiJs&1.3.12.2781'
'enableVideoShelfPreviews&video previews on hover in video shelf cards",default:\K!1&true&s&xpuiJs&1.2.96.200'
'enableViewMode&list . compact mode in entity pages",default:\K!1&true&s&xpuiJs&1.2.24.754&1.2.99.9999'
'enableWatchFeed&Enable Watch Feed feature",default:\K!1&true&s&xpuiJs&1.2.56.497'
'enableWatchFeedEntityPages&Watch Feed feature on entity pages",default:\K!1&true&s&xpuiJs&1.2.56.497'
'enableWhatsNewFeed&what.s new feed panel",default:\K!1&true&s&xpuiJs&1.2.12.902&1.2.16.947'
'enableWhatsNewFeedMainView&Whats new feed in the main view",default:\K!1&true&s&xpuiJs&1.2.17.832&1.2.45.454'
'enableWrapped2025ListenCount&displaying listen counts for tracks in Wrapped 2025 Your Top Songs playlists",default:\K!1&true&s&xpuiJs&1.2.80.349'
'enableYLXEnhancements&Your Library X Enhancements",default:\K!1&true&s&xpuiJs&1.2.18.997&1.2.50.335'
'enableYlxMultiSelect&multi selection in Your Library",default:\K!1&true&s&xpuiJs&1.2.72.435'
'enableYLXPrereleaseAlbums&album pre-releases in YLX",default:\K!1&true&s&xpuiJs&1.2.32.985'
'enableYLXPrereleaseAudiobooks&audiobook pre-releases in YLX",default:\K!1&true&s&xpuiJs&1.2.32.985&1.2.47.366'
'enableYLXPrereleases&album pre-releases in YLX",default:\K!1&true&s&xpuiJs&1.2.31.1205&1.2.31.1205'
'enableYlxReverseSorting&Enable reverse sort direction in Your Library",default:\K!1&true&s&xpuiJs&1.2.60.564&1.2.94.583'
'enableYLXTypeaheadSearch&jump to the first matching item",default:\K!1&true&s&xpuiJs&1.2.13.656'
'enableZoomSettingsUIDesktop&zoom settings from the settings page on Desktop",default:\K!1&true&s&xpuiJs&1.2.17.832&1.2.53.437'
'isVideoQualityEnabled&video quality settings and the in-player quality picker",default:\K!1&true&s&xpuiJs&1.2.84.194'
'saveButtonAlwaysVisible&Display save button always in whats new feed",default:\K!1&true&s&xpuiJs&1.2.20.1210&1.2.28.0'
'shareButtonPositioning&Share button positioning in NPV",values:.{1,3},default:.{1,4}NPV_\K(HIDDEN|VISIBLE_ON_HOVER)&ALWAYS_VISIBLE&s&xpuiJs&1.2.39.578&1.2.50.335'
'showWrappedBanner&Show Wrapped banner on wrapped genre page",default:\K!1&true&s&xpuiJs&1.1.87.612&1.2.53.440'
)
naEx=(
'musicVideoPlaybackA&\x62\x01\x80\x52\x64\x03\x80\x52\x05\x00\x80\x52\K...[\x94-\x97](?=.{24}\x62\x01\x80\x52\xE4\x04\x80\x52\x25\x00\x80\x52)&\x20\x00\x80\x52&gs&appBinary&1.2.85.519&&macOS&arm64&1'
'musicVideoPlaybackX&\x48\x8D\x0D....\xBA\x0B\x00\x00\x00\x41\xB8\x1B\x00\x00\x00\x45\x31\xC9\K\xE8....(?=\x88.{3,6}.{0,12}\x48\x8D\x35....\x48\x8D\x0D....\xBA\x0B\x00\x00\x00\x41\xB8\x27\x00\x00\x00\x41\xB9\x01\x00\x00\x00)&\xB8\x01\x00\x00\x00&gs&appBinary&1.2.86.502&&&x86_64&1'
'musicVideoPremiumA&\x62\x01\x80\x52\x04\x04\x80\x52\x25\x00\x80\x52\K...[\x94-\x97](?=.{24}\x62\x01\x80\x52\x04\x06\x80\x52\x05\x00\x80\x52)&\x00\x00\x80\x52&gs&appBinary&1.2.85.519&&macOS&arm64&1'
'musicVideoPremiumX&\x48\x8D\x0D....\xBA\x0B\x00\x00\x00\x41\xB8\x20\x00\x00\x00\x41\xB9\x01\x00\x00\x00\K\xE8....(?=\x88.{3,6}.{0,12}\x48\x8D\x35....\x48\x8D\x0D....\xBA\x0B\x00\x00\x00\x41\xB8\x30\x00\x00\x00\x45\x31\xC9)&\x31\xC0\x90\x90\x90&gs&appBinary&1.2.86.502&&&x86_64&1'
)
premiumExpEx=(
'addYourDJToLibraryOnPlayback&Add Your DJ to library on playback",default:\K!1&true&s&xpuiJs&1.2.6.861&1.2.50.335'
'enableJamBroadcasting&Jam broadcasting and scanning",default:\K!1&true&s&xpuiJs&1.2.45.451&1.2.59.518'
'enableJamNearbyJoining&Jam Nearby Joining Connect devices in Connect Picker",default:\K!1&true&s&xpuiJs&1.2.60.564'
'enableOfflineAlbumsListPlatform&offline albums loaded over List Platform",default::\K!1&true&s&xpuiJs&1.2.48.404'
'enableYourDJ&the .Your DJ. feature.,default:\K!1&true&s&xpuiJs&1.2.6.861'
'enableYourSoundCapsuleModal&showing a modal on desktop to users who have clicked on a Your Sound Capsule share link",default:\K!1&true&s&xpuiJs&1.2.38.720'
)

trap cleanup_temp_dirs EXIT
trap 'exit 130' HUP INT TERM

run_prepare
run_uninstall_check
run_interactive_check
run_install_check
run_core_start
run_patches
run_finish

printf "\xE2\x9C\x94\x20\x46\x69\x6E\x69\x73\x68\x65\x64\n\n"
exit 0