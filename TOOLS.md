# TOOLS.md - Local Notes

Skills define *how* tools work. This file is for *your* specifics — the stuff that's unique to your setup.

## What Goes Here

Things like:
- Camera names and locations
- SSH hosts and aliases
- Preferred voices for TTS
- Speaker/room names
- Device nicknames
- Anything environment-specific

## GitHub Configuration

### GitHub Credentials
- **Username**: `chenjingxiong`
- **Email**: `chenjingxiong@gmail.com`
- **Token**: Stored in `.env.local` (not committed to git for security)
- **Usage**: For creating repositories, pushing code, and other GitHub operations

### GitHub Repositories
- **vps-init**: https://github.com/chenjingxiong/vps-init
  - Automated VPS setup script
  - Local path: `/home/node/.openclaw/workspace/vps-init.sh`

## SSH Keys

### GitHub SSH Keys Location
- **Private key**: `/home/node/.openclaw/github_ssh_keys/id_rsa`
- **Public key**: `/home/node/.openclaw/github_ssh_keys/id_rsa.pub`
- **Email**: `chenjingxiong@gmail.com`
- **Note**: These keys are owned by root, may need special handling

## Examples

### Cameras
- living-room → Main area, 180° wide angle
- front-door → Entrance, motion-triggered

### SSH
- home-server → 192.168.1.100, user: admin

### TTS
- Preferred voice: "Nova" (warm, slightly British)
- Default speaker: Kitchen HomePod

## Why Separate?

Skills are shared. Your setup is yours. Keeping them apart means you can update skills without losing your notes, and share skills without leaking your infrastructure.

---

Add whatever helps you do your job. This is your cheat sheet.
