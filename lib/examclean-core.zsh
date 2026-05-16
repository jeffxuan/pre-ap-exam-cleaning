#!/usr/bin/env zsh

EXAMCLEAN_REPORT_DIR="${EXAMCLEAN_REPORT_DIR:-$HOME/Documents/ExamClean Reports}"
typeset -ga EXAMCLEAN_FINDINGS EXAMCLEAN_QUIT_APPS EXAMCLEAN_TARGETS EXAMCLEAN_CLEANUP_RESULTS EXAMCLEAN_TEXT_LINES EXAMCLEAN_ADMIN_KILL_PIDS
typeset -g EXAMCLEAN_LAST_REPORT=""

examclean_say() {
  printf "%s\n" "$*"
}

examclean_level_icon() {
  case "$1" in
    Critical) examclean_say "[!]" ;;
    High) examclean_say "[H]" ;;
    Medium) examclean_say "[M]" ;;
    *) examclean_say "[L]" ;;
  esac
}

examclean_add_rule() {
  EXAMCLEAN_RULE_NAMES+=("$1")
  EXAMCLEAN_RULE_MATCHES+=("$2")
  EXAMCLEAN_RULE_LEVELS+=("$3")
  EXAMCLEAN_RULE_REASONS+=("$4")
  EXAMCLEAN_RULE_QUIT_NAMES+=("$5")
}

examclean_any_match() {
  local haystack="$1"
  local raw_patterns="$2"
  local -a patterns
  patterns=("${(@s:||:)raw_patterns}")

  local pattern
  for pattern in "${patterns[@]}"; do
    if [[ -n "$pattern" && "$haystack" == *"$pattern"* ]]; then
      return 0
    fi
  done

  return 1
}

examclean_load_rules() {
  typeset -ga EXAMCLEAN_RULE_NAMES EXAMCLEAN_RULE_MATCHES EXAMCLEAN_RULE_LEVELS EXAMCLEAN_RULE_REASONS EXAMCLEAN_RULE_QUIT_NAMES
  EXAMCLEAN_RULE_NAMES=()
  EXAMCLEAN_RULE_MATCHES=()
  EXAMCLEAN_RULE_LEVELS=()
  EXAMCLEAN_RULE_REASONS=()
  EXAMCLEAN_RULE_QUIT_NAMES=()

  examclean_add_rule "WeChat" "/wechat.app/" "Critical" "Messaging apps can show notifications during the exam." "WeChat"
  examclean_add_rule "QQ" "/qq.app/" "Critical" "Messaging apps can show notifications during the exam." "QQ"
  examclean_add_rule "Discord" "/discord.app/" "Critical" "Chat and voice apps can show calls, messages, or overlays." "Discord"
  examclean_add_rule "Telegram" "/telegram.app/" "Critical" "Messaging apps can show notifications during the exam." "Telegram"
  examclean_add_rule "Douyin" "/抖音.app/||douyin||aweme||bytedance.douyin" "Critical" "Short-video/social apps can show notifications, audio, overlays, and background network activity." "抖音"
  examclean_add_rule "TikTok" "/tiktok.app/||tiktok" "Critical" "Short-video/social apps can show notifications, audio, overlays, and background network activity." "TikTok"
  examclean_add_rule "Messages" "/messages.app/" "High" "System messaging can show incoming texts." "Messages"
  examclean_add_rule "FaceTime" "/facetime.app/" "High" "Calls can interrupt the exam." "FaceTime"
  examclean_add_rule "Mail" "/mail.app/" "Medium" "Mail clients can show notification banners." "Mail"
  examclean_add_rule "Calendar" "/calendar.app/contents/macos/calendar" "Medium" "Calendar alerts can appear over other apps." "Calendar"
  examclean_add_rule "Zoom" "/zoom.us.app/" "Critical" "Meeting apps can show calls, overlays, and screen-sharing controls." "zoom.us"
  examclean_add_rule "Microsoft Teams" "/microsoft teams.app/" "Critical" "Meeting apps can show calls, chats, and overlays." "Microsoft Teams"
  examclean_add_rule "Slack" "/slack.app/" "Critical" "Chat apps can show notifications during the exam." "Slack"
  examclean_add_rule "Google Chrome" "/google chrome.app/" "High" "Browsers and extensions can produce pop-ups and notifications." "Google Chrome"
  examclean_add_rule "Safari" "/safari.app/" "High" "Browsers and website notifications can interrupt the exam." "Safari"
  examclean_add_rule "Firefox" "/firefox.app/" "High" "Browsers and extensions can produce pop-ups and notifications." "Firefox"
  examclean_add_rule "Arc" "/arc.app/" "High" "Browsers and extensions can produce pop-ups and notifications." "Arc"
  examclean_add_rule "Dropbox" "/dropbox.app/" "Medium" "Cloud sync clients can show sync or conflict notifications." "Dropbox"
  examclean_add_rule "OneDrive" "/onedrive.app/" "Medium" "Cloud sync clients can show sync or account notifications." "OneDrive"
  examclean_add_rule "Google Drive" "/google drive.app/" "Medium" "Cloud sync clients can show sync or account notifications." "Google Drive"
  examclean_add_rule "UU Booster" "/uubooster.app/||uubooster||com.netease.uumac||netease.uumac" "Critical" "Game accelerators can change network routing and keep privileged helper services running." "UUBooster"
  examclean_add_rule "LeiGod Accelerator" "/leigod.app/||leigod||雷神" "Critical" "Game accelerators can change network routing and keep helper services running." "LeiGod"
  examclean_add_rule "QiYou Accelerator" "/qiyou.app/||qiyou||奇游" "Critical" "Game accelerators can change network routing and keep helper services running." "QiYou"
  examclean_add_rule "XunYou Accelerator" "/xunyou.app/||xunyou||迅游" "Critical" "Game accelerators can change network routing and keep helper services running." "XunYou"
  examclean_add_rule "GoLink Accelerator" "/golink.app/||golink" "Critical" "Game accelerators can change network routing and keep helper services running." "GoLink"
  examclean_add_rule "GearUP Booster" "/gearup booster.app/||gearup" "Critical" "Game accelerators can change network routing and keep helper services running." "GearUP Booster"
  examclean_add_rule "Biubiu Accelerator" "/biubiu.app/||biubiu" "Critical" "Game accelerators can change network routing and keep helper services running." "Biubiu"
  examclean_add_rule "Clash Verge" "/clash verge.app/||clash-verge||verge-mihomo||mihomo" "Critical" "VPN/proxy clients can change network routing and keep background proxy services running." "Clash Verge"
  examclean_add_rule "ClashX" "/clashx.app/||clashx" "Critical" "VPN/proxy clients can change network routing and keep background proxy services running." "ClashX"
  examclean_add_rule "Surge" "/surge.app/||/surge " "Critical" "VPN/proxy clients can change network routing and install network extensions." "Surge"
  examclean_add_rule "Tailscale" "/tailscale.app/||tailscaled||tailscale-ipnextension" "Critical" "VPN clients can keep a background tunnel running after the window is closed." "Tailscale"
  examclean_add_rule "WireGuard" "/wireguard.app/||wireguard-go" "Critical" "VPN clients can keep a background tunnel running after the window is closed." "WireGuard"
  examclean_add_rule "Tunnelblick" "/tunnelblick.app/||openvpn" "Critical" "VPN clients can keep OpenVPN tunnels running in the background." "Tunnelblick"
  examclean_add_rule "OpenVPN Connect" "/openvpn connect.app/||openvpn connect" "Critical" "VPN clients can keep network tunnels running in the background." "OpenVPN Connect"
  examclean_add_rule "Cisco Secure Client" "anyconnect||vpnagentd||cisco secure client" "Critical" "Enterprise VPN clients can keep background agents running after the UI is closed." "Cisco Secure Client"
  examclean_add_rule "GlobalProtect" "globalprotect||pangps||pangpa" "Critical" "Enterprise VPN clients can keep background agents running after the UI is closed." "GlobalProtect"
  examclean_add_rule "Cloudflare WARP" "/cloudflare warp.app/||cloudflare warp||warp-svc" "Critical" "VPN/proxy clients can change network routing and keep background services running." "Cloudflare WARP"
  examclean_add_rule "Proton VPN" "/proton vpn.app/||protonvpn" "Critical" "VPN clients can keep network tunnels running in the background." "Proton VPN"
  examclean_add_rule "NordVPN" "/nordvpn.app/||nordvpn" "Critical" "VPN clients can keep network tunnels running in the background." "NordVPN"
  examclean_add_rule "ExpressVPN" "/expressvpn.app/||expressvpn" "Critical" "VPN clients can keep network tunnels running in the background." "ExpressVPN"
  examclean_add_rule "Mullvad VPN" "/mullvad vpn.app/||mullvad" "Critical" "VPN clients can keep network tunnels running in the background." "Mullvad VPN"
  examclean_add_rule "Viscosity" "/viscosity.app/||viscosity" "Critical" "VPN clients can keep network tunnels running in the background." "Viscosity"
  examclean_add_rule "ZeroTier One" "/zerotier one.app/||zerotier-one" "Critical" "Virtual network clients can keep background network services running." "ZeroTier One"
  examclean_add_rule "sing-box" "sing-box" "Critical" "Proxy/VPN cores can keep network routing active without a visible app window." ""
  examclean_add_rule "v2ray/Xray" "v2ray||xray" "Critical" "Proxy/VPN cores can keep network routing active without a visible app window." ""
  examclean_add_rule "Steam" "steam" "High" "Game clients can show overlays, updates, and friend notifications." "Steam"
  examclean_add_rule "OBS" "/obs.app/" "Critical" "Recording and streaming tools are high risk in secure testing." "OBS"
  examclean_add_rule "Loom" "/loom.app/" "Critical" "Recording tools are high risk in secure testing." "Loom"
  examclean_add_rule "ScreenFlow" "/screenflow.app/" "Critical" "Recording tools are high risk in secure testing." "ScreenFlow"
  examclean_add_rule "TeamViewer" "/teamviewer.app/" "Critical" "Remote access tools are high risk in secure testing." "TeamViewer"
  examclean_add_rule "AnyDesk" "/anydesk.app/" "Critical" "Remote access tools are high risk in secure testing." "AnyDesk"
  examclean_add_rule "Parallels" "/parallels desktop.app/" "High" "Virtualization tools can create confusing background activity." "Parallels Desktop"
  examclean_add_rule "Grammarly" "/grammarly" "High" "Writing assistant overlays can appear in text fields." "Grammarly Desktop"
  examclean_add_rule "Raycast" "/raycast.app/" "Medium" "Launcher utilities can show overlays and background reminders." "Raycast"
  examclean_add_rule "Alfred" "/alfred" "Medium" "Launcher utilities can show overlays." "Alfred 5"
  examclean_add_rule "Notion" "/notion.app/" "Medium" "Productivity apps can show reminders and sync notifications." "Notion"
  examclean_add_rule "ChatGPT" "/chatgpt.app/" "Critical" "AI assistant apps should not be running during secure testing." "ChatGPT"
}

examclean_scan_proxy_settings() {
  local services service web secure socks
  services="$(/usr/sbin/networksetup -listallnetworkservices 2>/dev/null | /usr/bin/tail -n +2 || true)"

  while IFS= read -r service; do
    [[ -z "$service" || "$service" == \** ]] && continue

    web="$(/usr/sbin/networksetup -getwebproxy "$service" 2>/dev/null | /usr/bin/awk -F': ' '/Enabled/ {print $2}' || true)"
    secure="$(/usr/sbin/networksetup -getsecurewebproxy "$service" 2>/dev/null | /usr/bin/awk -F': ' '/Enabled/ {print $2}' || true)"
    socks="$(/usr/sbin/networksetup -getsocksfirewallproxy "$service" 2>/dev/null | /usr/bin/awk -F': ' '/Enabled/ {print $2}' || true)"

    if [[ "$web" == "Yes" || "$secure" == "Yes" || "$socks" == "Yes" ]]; then
      EXAMCLEAN_FINDINGS+=("Critical|System Proxy|HTTP/HTTPS/SOCKS proxy is enabled on $service and can route exam traffic through a proxy.|proxy $service web=$web https=$secure socks=$socks")
    fi
  done <<< "$services"
}

examclean_scan() {
  examclean_load_rules
  EXAMCLEAN_FINDINGS=()
  EXAMCLEAN_QUIT_APPS=()
  EXAMCLEAN_TARGETS=()
  typeset -A seen_rules seen_targets

  local process_list process_list_lower
  process_list="$(/bin/ps -axo pid=,comm=)"
  process_list_lower="$(printf "%s\n" "$process_list" | /usr/bin/tr '[:upper:]' '[:lower:]')"
  local -a process_lines process_lower_lines
  process_lines=("${(@f)process_list}")
  process_lower_lines=("${(@f)process_list_lower}")

  local i line_index name match level reason quit_name line lower pid
  for (( i = 1; i <= ${#EXAMCLEAN_RULE_NAMES}; i++ )); do
    name="${EXAMCLEAN_RULE_NAMES[$i]}"
    match="${EXAMCLEAN_RULE_MATCHES[$i]}"
    level="${EXAMCLEAN_RULE_LEVELS[$i]}"
    reason="${EXAMCLEAN_RULE_REASONS[$i]}"
    quit_name="${EXAMCLEAN_RULE_QUIT_NAMES[$i]}"

    for (( line_index = 1; line_index <= ${#process_lines}; line_index++ )); do
      line="${process_lines[$line_index]}"
      lower="${process_lower_lines[$line_index]}"
      if examclean_any_match "$lower" "$match" && [[ "$lower" != *"examclean"* ]]; then
        pid="${${line##[[:space:]]}%%[[:space:]]*}"
        if [[ -n "$pid" && -z "${seen_targets[$pid]:-}" ]]; then
          seen_targets[$pid]=1
          EXAMCLEAN_TARGETS+=("$pid|$name|$line")
        fi
        if [[ -z "${seen_rules[$name]:-}" ]]; then
          seen_rules[$name]=1
          EXAMCLEAN_FINDINGS+=("$level|$name|$reason|${line}")
          if [[ -n "$quit_name" ]]; then
            EXAMCLEAN_QUIT_APPS+=("$quit_name")
          fi
        fi
      fi
    done
  done

  examclean_scan_proxy_settings
}

examclean_build_text_lines() {
  EXAMCLEAN_TEXT_LINES=()
  EXAMCLEAN_TEXT_LINES+=("ExamClean")
  EXAMCLEAN_TEXT_LINES+=("Pre-exam cleanup for Bluebook/AP testing")
  EXAMCLEAN_TEXT_LINES+=("")

  if (( ${#EXAMCLEAN_FINDINGS} == 0 )); then
    EXAMCLEAN_TEXT_LINES+=("No known risky apps found in the current process list.")
  else
    EXAMCLEAN_TEXT_LINES+=("Risky apps found:")
    local finding level name reason line
    for finding in "${EXAMCLEAN_FINDINGS[@]}"; do
      IFS="|" read -r level name reason line <<< "$finding"
      EXAMCLEAN_TEXT_LINES+=("- $(examclean_level_icon "$level") $name")
      EXAMCLEAN_TEXT_LINES+=("  $reason")
      EXAMCLEAN_TEXT_LINES+=("  $line")
    done
  fi

  EXAMCLEAN_TEXT_LINES+=("")
  EXAMCLEAN_TEXT_LINES+=("Manual checks before opening Bluebook:")
  EXAMCLEAN_TEXT_LINES+=("- Turn on Do Not Disturb / Focus.")
  EXAMCLEAN_TEXT_LINES+=("- Pause automatic software updates if one is pending.")
  EXAMCLEAN_TEXT_LINES+=("- Plug in power and keep Wi-Fi stable.")
  EXAMCLEAN_TEXT_LINES+=("- Restart the computer if memory pressure feels high or apps were frozen.")
  EXAMCLEAN_TEXT_LINES+=("- Turn off VPN/proxy clients and confirm their menu bar icons are gone.")
  EXAMCLEAN_TEXT_LINES+=("- Run Bluebook device check before exam day.")
  EXAMCLEAN_TEXT_LINES+=("")
  EXAMCLEAN_TEXT_LINES+=("Before the exam: open Bluebook only after this tool exits.")
  EXAMCLEAN_TEXT_LINES+=("ExamClean does not run during the exam.")
}

examclean_print_text() {
  examclean_build_text_lines
  printf "%s\n" "${EXAMCLEAN_TEXT_LINES[@]}"
}

examclean_quit_risky_apps() {
  local -a unique_apps
  local app
  unique_apps=("${(@u)EXAMCLEAN_QUIT_APPS}")

  for app in "${unique_apps[@]}"; do
    [[ -z "$app" ]] && continue
    if /usr/bin/osascript -e "application \"$app\" is running" 2>/dev/null | /usr/bin/grep -q true; then
      /usr/bin/osascript -e "with timeout of 3 seconds" -e "tell application \"$app\" to quit" -e "end timeout" >/dev/null 2>&1 || true
      EXAMCLEAN_CLEANUP_RESULTS+=("Quit request sent to $app")
    fi
  done
}

examclean_stop_target_processes() {
  local -a unique_targets
  EXAMCLEAN_ADMIN_KILL_PIDS=()
  local target pid name line output
  unique_targets=("${(@u)EXAMCLEAN_TARGETS}")

  for target in "${unique_targets[@]}"; do
    IFS="|" read -r pid name line <<< "$target"
    pid="${pid//[[:space:]]/}"
    [[ -z "$pid" || "$pid" == "$$" ]] && continue

    if /bin/kill -0 "$pid" >/dev/null 2>&1; then
      output="$(/bin/kill -TERM "$pid" 2>&1 || true)"
      if [[ -z "$output" ]]; then
        EXAMCLEAN_CLEANUP_RESULTS+=("Stopped $name process $pid")
      else
        EXAMCLEAN_CLEANUP_RESULTS+=("Could not stop $name process $pid: $output")
        if [[ "$output" == *"Operation not permitted"* || "$output" == *"not permitted"* ]]; then
          EXAMCLEAN_ADMIN_KILL_PIDS+=("$pid")
        fi
      fi
    fi
  done

  examclean_try_admin_stop_processes
}

examclean_try_admin_stop_processes() {
  local -a unique_admin_pids
  unique_admin_pids=("${(@u)EXAMCLEAN_ADMIN_KILL_PIDS}")
  (( ${#unique_admin_pids} == 0 )) && return 0

  local pid_args output
  pid_args="${(j: :)unique_admin_pids}"
  output="$(/usr/bin/osascript -e "do shell script \"/bin/kill -TERM $pid_args\" with administrator privileges with prompt \"ExamClean needs administrator permission to stop VPN/proxy helper processes before opening Bluebook.\"" 2>&1 || true)"
  if [[ -z "$output" ]]; then
    EXAMCLEAN_CLEANUP_RESULTS+=("Stopped privileged helper process(es): $pid_args")
  else
    EXAMCLEAN_CLEANUP_RESULTS+=("Could not stop privileged helper process(es) $pid_args: $output")
  fi
}

examclean_stop_known_launchd_jobs() {
  local -a labels
  local label output
  labels=(
    "system/io.github.clash-verge-rev.clash-verge-rev.service"
    "system/com.netease.uumac.helper"
    "gui/$UID/com.valvesoftware.steam.ipctool"
    "gui/$UID/com.valvesoftware.steamclean"
  )

  for label in "${labels[@]}"; do
    if ! /bin/launchctl print "$label" >/dev/null 2>&1; then
      continue
    fi

    output="$(/bin/launchctl bootout "$label" 2>&1 || true)"
    if [[ -z "$output" ]]; then
      EXAMCLEAN_CLEANUP_RESULTS+=("Stopped launchd job $label")
    elif [[ "$output" == *"Operation not permitted"* || "$output" == *"not privileged"* || "$output" == *"Bootstrap failed: 5"* ]]; then
      output="$(/usr/bin/osascript -e "do shell script \"/bin/launchctl bootout $label\" with administrator privileges with prompt \"ExamClean needs administrator permission to stop VPN/proxy or game helper services before opening Bluebook.\"" 2>&1 || true)"
      if [[ -z "$output" ]]; then
        EXAMCLEAN_CLEANUP_RESULTS+=("Stopped privileged launchd job $label")
      else
        EXAMCLEAN_CLEANUP_RESULTS+=("Could not stop launchd job $label: $output")
      fi
    elif [[ "$output" != *"No such process"* && "$output" != *"Could not find service"* ]]; then
      EXAMCLEAN_CLEANUP_RESULTS+=("Could not stop launchd job $label: $output")
    fi
  done

  output="$(/bin/launchctl remove com.valvesoftware.steam.ipctool 2>&1 || true)"
  if [[ -z "$output" ]]; then
    EXAMCLEAN_CLEANUP_RESULTS+=("Removed launchd job com.valvesoftware.steam.ipctool")
  elif [[ "$output" != *"Could not find service"* && "$output" != *"No such process"* ]]; then
    EXAMCLEAN_CLEANUP_RESULTS+=("Could not remove launchd job com.valvesoftware.steam.ipctool: $output")
  fi
}

examclean_disable_proxy_settings() {
  local services service output
  services="$(/usr/sbin/networksetup -listallnetworkservices 2>/dev/null | /usr/bin/tail -n +2 || true)"

  while IFS= read -r service; do
    [[ -z "$service" || "$service" == \** ]] && continue
    for mode in webproxy securewebproxy socksfirewallproxy; do
      output="$(/usr/sbin/networksetup -set${mode}state "$service" off 2>&1 || true)"
      if [[ -z "$output" ]]; then
        EXAMCLEAN_CLEANUP_RESULTS+=("Disabled $mode on $service")
      else
        EXAMCLEAN_CLEANUP_RESULTS+=("Could not disable $mode on $service: $output")
      fi
    done
  done <<< "$services"
}

examclean_cleanup_risky_items() {
  EXAMCLEAN_CLEANUP_RESULTS=()
  examclean_quit_risky_apps
  sleep 1
  examclean_stop_known_launchd_jobs
  examclean_stop_target_processes
  sleep 1
  examclean_scan
  examclean_stop_target_processes
  examclean_disable_proxy_settings
  sleep 1
}

examclean_keep_only_vpn_targets() {
  local -a filtered_findings filtered_quit_apps filtered_targets
  local finding level name rest target pid target_name line app

  for finding in "${EXAMCLEAN_FINDINGS[@]}"; do
    IFS="|" read -r level name rest line <<< "$finding"
    if [[ "$level" == "Critical" && ( "$name" == *"VPN"* || "$name" == *"Clash"* || "$name" == "Surge" || "$name" == "Tailscale" || "$name" == "WireGuard" || "$name" == "Tunnelblick" || "$name" == "OpenVPN Connect" || "$name" == "Cisco Secure Client" || "$name" == "GlobalProtect" || "$name" == "Cloudflare WARP" || "$name" == "sing-box" || "$name" == "v2ray/Xray" || "$name" == "System Proxy" ) ]]; then
      filtered_findings+=("$finding")
    fi
  done

  for target in "${EXAMCLEAN_TARGETS[@]}"; do
    IFS="|" read -r pid target_name line <<< "$target"
    if [[ "$target_name" == *"VPN"* || "$target_name" == *"Clash"* || "$target_name" == "Surge" || "$target_name" == "Tailscale" || "$target_name" == "WireGuard" || "$target_name" == "Tunnelblick" || "$target_name" == "OpenVPN Connect" || "$target_name" == "Cisco Secure Client" || "$target_name" == "GlobalProtect" || "$target_name" == "Cloudflare WARP" || "$target_name" == "sing-box" || "$target_name" == "v2ray/Xray" ]]; then
      filtered_targets+=("$target")
    fi
  done

  for app in "${EXAMCLEAN_QUIT_APPS[@]}"; do
    if [[ "$app" == *"VPN"* || "$app" == *"Clash"* || "$app" == "Surge" || "$app" == "Tailscale" || "$app" == "WireGuard" || "$app" == "Tunnelblick" || "$app" == "OpenVPN Connect" || "$app" == "Cisco Secure Client" || "$app" == "GlobalProtect" || "$app" == "Cloudflare WARP" ]]; then
      filtered_quit_apps+=("$app")
    fi
  done

  EXAMCLEAN_FINDINGS=("${filtered_findings[@]}")
  EXAMCLEAN_TARGETS=("${filtered_targets[@]}")
  EXAMCLEAN_QUIT_APPS=("${filtered_quit_apps[@]}")
}

examclean_escape_html() {
  printf "%s" "$1" | /usr/bin/sed \
    -e 's/&/\&amp;/g' \
    -e 's/</\&lt;/g' \
    -e 's/>/\&gt;/g' \
    -e 's/"/\&quot;/g'
}

examclean_write_text_report() {
  /bin/mkdir -p "$EXAMCLEAN_REPORT_DIR"
  local timestamp report
  timestamp="$(/bin/date -u +"%Y-%m-%dT%H-%M-%SZ")"
  report="$EXAMCLEAN_REPORT_DIR/examclean-$timestamp.txt"
  examclean_build_text_lines
  {
    examclean_say "ExamClean pre-exam report"
    examclean_say "Generated: $timestamp"
    examclean_say ""
    examclean_say "Important boundary:"
    examclean_say "ExamClean is designed to run before opening Bluebook, then exit. It is not an exam-time background monitor."
    examclean_say ""
    printf "%s\n" "${EXAMCLEAN_TEXT_LINES[@]}"
    if (( ${#EXAMCLEAN_CLEANUP_RESULTS} > 0 )); then
      examclean_say ""
      examclean_say "Cleanup actions:"
      printf -- "- %s\n" "${EXAMCLEAN_CLEANUP_RESULTS[@]}"
    fi
  } > "$report"
  EXAMCLEAN_LAST_REPORT="$report"
}

examclean_write_html_report() {
  /bin/mkdir -p "$EXAMCLEAN_REPORT_DIR"
  local timestamp report status_class status_text
  timestamp="$(/bin/date -u +"%Y-%m-%dT%H-%M-%SZ")"
  report="$EXAMCLEAN_REPORT_DIR/examclean-$timestamp.html"

  if (( ${#EXAMCLEAN_FINDINGS} == 0 )); then
    status_class="clear"
    status_text="No risky apps found"
  else
    status_class="warn"
    status_text="${#EXAMCLEAN_FINDINGS} risky app(s) found"
  fi

  {
    cat <<HTML
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>ExamClean Report</title>
  <style>
    :root { color-scheme: light; --ink: #18212f; --muted: #596577; --line: #d8dee8; --bg: #f7f9fc; --panel: #ffffff; --ok: #13795b; --warn: #b42318; --amber: #9a6700; }
    * { box-sizing: border-box; }
    body { margin: 0; font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; color: var(--ink); background: var(--bg); }
    main { width: min(960px, calc(100vw - 32px)); margin: 32px auto; }
    header { display: flex; justify-content: space-between; gap: 24px; align-items: flex-start; padding-bottom: 20px; border-bottom: 1px solid var(--line); }
    h1 { margin: 0 0 8px; font-size: 32px; line-height: 1.1; letter-spacing: 0; }
    p { color: var(--muted); line-height: 1.55; margin: 0; }
    .status { border: 1px solid var(--line); background: var(--panel); padding: 12px 14px; border-radius: 8px; min-width: 190px; text-align: right; font-weight: 700; }
    .status.clear { color: var(--ok); }
    .status.warn { color: var(--warn); }
    section { padding: 22px 0; border-bottom: 1px solid var(--line); }
    h2 { margin: 0 0 12px; font-size: 18px; letter-spacing: 0; }
    .finding { background: var(--panel); border: 1px solid var(--line); border-left: 4px solid var(--amber); border-radius: 8px; padding: 14px; margin: 10px 0; }
    .finding.Critical { border-left-color: var(--warn); }
    .finding.High { border-left-color: #d97706; }
    .finding.Medium { border-left-color: #6f7f12; }
    .finding h3 { margin: 0 0 6px; font-size: 16px; letter-spacing: 0; }
    code { display: block; white-space: pre-wrap; overflow-wrap: anywhere; margin-top: 8px; padding: 10px; background: #f0f3f8; border-radius: 6px; color: #253042; }
    ul { margin: 0; padding-left: 20px; color: var(--ink); line-height: 1.7; }
    .boundary { background: #fff8e6; border: 1px solid #eed490; border-radius: 8px; padding: 14px; color: #4d3800; }
    @media (max-width: 640px) { header { display: block; } .status { text-align: left; margin-top: 16px; } h1 { font-size: 28px; } }
  </style>
</head>
<body>
<main>
  <header>
    <div>
      <h1>ExamClean</h1>
      <p>Pre-exam cleanup report for Bluebook/AP testing.</p>
    </div>
    <div class="status $status_class">$status_text</div>
  </header>
  <section>
    <h2>Safety Boundary</h2>
    <div class="boundary">Run ExamClean before opening Bluebook. After cleanup, close this report and open Bluebook manually. ExamClean is not designed to run during the exam.</div>
  </section>
  <section>
    <h2>Risky Apps</h2>
HTML
    if (( ${#EXAMCLEAN_FINDINGS} == 0 )); then
      cat <<HTML
    <p>No known risky apps were found in the current process list.</p>
HTML
    else
      local finding level name reason line
      for finding in "${EXAMCLEAN_FINDINGS[@]}"; do
        IFS="|" read -r level name reason line <<< "$finding"
        cat <<HTML
    <article class="finding $(examclean_escape_html "$level")">
      <h3>$(examclean_escape_html "$level"): $(examclean_escape_html "$name")</h3>
      <p>$(examclean_escape_html "$reason")</p>
      <code>$(examclean_escape_html "$line")</code>
    </article>
HTML
      done
    fi
    cat <<HTML
  </section>
HTML
    if (( ${#EXAMCLEAN_CLEANUP_RESULTS} > 0 )); then
      cat <<HTML
  <section>
    <h2>Cleanup Actions</h2>
    <ul>
HTML
      local cleanup_result
      for cleanup_result in "${EXAMCLEAN_CLEANUP_RESULTS[@]}"; do
        cat <<HTML
      <li>$(examclean_escape_html "$cleanup_result")</li>
HTML
      done
      cat <<HTML
    </ul>
  </section>
HTML
    fi
    cat <<HTML
  <section>
    <h2>Final Checklist</h2>
    <ul>
      <li>Turn on Do Not Disturb / Focus.</li>
      <li>Pause automatic software updates if one is pending.</li>
      <li>Plug in power and keep Wi-Fi stable.</li>
      <li>Restart the computer if memory pressure feels high or apps were frozen.</li>
      <li>Turn off VPN/proxy clients and confirm their menu bar icons are gone.</li>
      <li>Run Bluebook device check before exam day.</li>
      <li>Open Bluebook only after ExamClean exits.</li>
    </ul>
  </section>
</main>
</body>
</html>
HTML
  } > "$report"
  EXAMCLEAN_LAST_REPORT="$report"
}
