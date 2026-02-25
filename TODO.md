# Terminus — Feature Roadmap

## Phase 1: UI Overhaul
- [ ] Integrate `shadcn_flutter` for polished, dark-mode-first component system
- [ ] Redesign home screen — host cards with status indicators, grouped sections
- [ ] Redesign settings screen with shadcn components
- [ ] Redesign add/edit host form with shadcn inputs, toggles, selectors
- [ ] Consistent color tokens and typography across all screens
- [ ] App icon and splash screen refresh

## Phase 2: Keyboard Customization
- [ ] Customizable keyboard bar — let users add/remove/reorder keys
- [ ] Preset key palette: ESC, TAB, CTRL+A-Z, arrows, pipe, tilde, brackets, etc.
- [ ] Drag-to-reorder in settings
- [ ] Persist custom layout per-host (or global default)
- [ ] Long-press a key to edit or remove it

## Phase 3: AI Assistant (Claude API)
- [ ] Add Claude API key field in settings (stored in secure storage)
- [ ] Command assistant panel — slide-up chat from terminal screen
- [ ] Natural language → shell command generation ("show disk usage" → `du -sh * | sort -rh`)
- [ ] Tap-to-inject generated command into terminal
- [ ] Error explainer — select failed output, AI explains the error + suggests fix
- [ ] Context-aware — send recent terminal output as context for better suggestions
- [ ] Token usage display / cost tracking in settings

## Phase 4: Terminal Power Features
- [ ] Session tabs — multiple SSH sessions, swipe or tab bar to switch
- [ ] Auto-reconnect on network drop with exponential backoff
- [ ] Snippets/macros — save and run frequently used commands
- [ ] Copy/paste from terminal text selection
- [ ] Search within terminal scrollback (CTRL+F equivalent)

## Phase 5: SFTP Improvements
- [ ] File download to device
- [ ] File upload from device
- [ ] Create new directory
- [ ] Rename files/directories
- [ ] Delete files/directories (with confirmation)
- [ ] File preview (text, images)
- [ ] Pull-to-refresh
- [ ] Breadcrumb path navigation bar

## Phase 6: Host Management
- [ ] Host folders/groups (Work, Home, Cloud, etc.)
- [ ] Search/filter hosts
- [ ] Duplicate host (clone + tweak)
- [ ] Import/export hosts as JSON backup
- [ ] Host reachability ping — green/red dot on host list
- [ ] Connection history with timestamps

## Phase 7: Security
- [ ] Biometric app lock (fingerprint/face) before showing hosts
- [ ] SSH key generation (Ed25519) — currently stubbed out
- [ ] Known hosts verification (instead of accepting all host keys)
- [ ] Auto-lock after timeout

## Phase 8: VNC Improvements
- [ ] On-screen keyboard input for VNC sessions
- [ ] Right-click / long-press gesture
- [ ] Clipboard sync (phone ↔ remote desktop)
- [ ] Adaptive framerate / quality based on connection speed

## Phase 9: Nice-to-Haves
- [ ] Port forwarding manager UI
- [ ] Wake-on-LAN (wake sleeping machines before connecting)
- [ ] Local on-device terminal (no SSH)
- [ ] Notification on disconnect
- [ ] Widget for quick-connect to favorite host
