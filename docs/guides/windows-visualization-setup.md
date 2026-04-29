# GitNexus Conversation Visualization — Windows Setup Guide

This guide explains how to run the GitNexus web UI on Windows so you can visualize codebase graphs and have AI-powered conversations about your code.

The web UI uses React + Sigma.js (WebGL) for interactive graph rendering and a streaming AI chat panel that highlights graph nodes in real time as the assistant analyzes your code.

---

## Approach 1: Docker Desktop (recommended)

Docker requires no native C++ build toolchain and is the fastest way to get running.

### Prerequisites

| Tool | Where to get it |
|------|----------------|
| Docker Desktop for Windows | https://www.docker.com/products/docker-desktop/ |
| Git for Windows | https://git-scm.com/download/win |

Enable the **WSL 2 backend** when Docker Desktop prompts during installation (it is the default).

### Steps

1. **Clone the repository**

   ```powershell
   git clone https://github.com/rayeed221/gitnexus.git
   cd gitnexus
   ```

2. **Start both services**

   ```powershell
   docker compose up -d
   ```

   This pulls two prebuilt images from GitHub Container Registry and starts:

   | Service | URL | Purpose |
   |---------|-----|---------|
   | `gitnexus-server` | http://localhost:4747 | REST API + MCP stdio server |
   | `gitnexus-web` | http://localhost:4173 | Web visualization UI |

   Both containers restart automatically unless you explicitly stop them.

3. **Open the visualization**

   Navigate to **http://localhost:4173** in any browser. The graph canvas loads once you have an indexed repository.

4. **Index a repository**

   In a separate terminal, go to the repository you want to visualize and run:

   ```powershell
   npx gitnexus@latest analyze
   ```

   The analysis output is stored in a named Docker volume (`gitnexus-data`) so it persists across container restarts.

5. **Stop the services**

   ```powershell
   docker compose down
   ```

### Automated setup script

A PowerShell script is provided at `scripts/setup-windows.ps1` that performs the above steps and checks prerequisites automatically. Run it from an elevated PowerShell prompt:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\scripts\setup-windows.ps1
```

---

## Approach 2: Native Node.js

Use this only when Docker is unavailable. The CLI has native tree-sitter bindings that require a C++ build toolchain.

### Prerequisites

| Tool | Minimum version | Notes |
|------|----------------|-------|
| Node.js | 20.19.0 or ≥ 22.12.0 | Use the LTS installer from https://nodejs.org/ |
| Git | any recent | https://git-scm.com/download/win |
| Python | 3.x | Needed by `node-gyp` |
| C++ build tools | — | See options below |

**C++ build tools — choose one:**

- **Option A (easiest):** Install [Visual Studio 2022 Community](https://visualstudio.microsoft.com/) and select the **"Desktop development with C++"** workload. Python is bundled.
- **Option B:** Run the following in an elevated PowerShell to install the lightweight build tools:
  ```powershell
  npm install -g windows-build-tools
  ```

### Steps

1. **Clone the repository**

   ```powershell
   git clone https://github.com/rayeed221/gitnexus.git
   cd gitnexus
   ```

2. **Build the CLI and API server**

   ```powershell
   cd gitnexus
   npm install       # compiles native tree-sitter bindings
   npm run build     # TypeScript → dist/
   cd ..
   ```

   > Warnings about `tree-sitter-kotlin` and `tree-sitter-swift` are safe to ignore.

3. **Install web UI dependencies**

   ```powershell
   cd gitnexus-web
   npm install
   cd ..
   ```

4. **Start the API server** (keep this terminal open)

   ```powershell
   cd gitnexus
   node dist/cli/index.js serve
   ```

   The server listens on http://localhost:4747.

5. **Start the web UI** (open a second terminal)

   ```powershell
   cd gitnexus-web
   npm run dev
   ```

   The Vite dev server opens at http://localhost:5173.

6. **Index a repository** (open a third terminal, navigate to the target repo)

   ```powershell
   node C:\path\to\gitnexus\dist\cli\index.js analyze
   ```

7. **Open the visualization**

   Navigate to **http://localhost:5173** in your browser.

### Windows-specific MCP setup

If you want AI editors (Claude Code, Cursor) to use GitNexus as an MCP server, the Windows command differs from the macOS/Linux docs:

```powershell
# Windows
claude mcp add gitnexus -- cmd /c npx -y gitnexus@latest mcp

# macOS / Linux (for reference only)
claude mcp add gitnexus -- npx -y gitnexus@latest mcp
```

---

## Troubleshooting

| Problem | Fix |
|---------|-----|
| `docker compose` not recognized | Update Docker Desktop; older versions use `docker-compose` (with hyphen) |
| Port 4747 or 4173 already in use | Change `SERVER_HOST_PORT` or `WEB_HOST_PORT` in a `.env` file beside `docker-compose.yaml` |
| `node-gyp` build failure | Confirm Python 3 and C++ build tools are installed; run `npm config set msvs_version 2022` |
| Graph canvas is blank after indexing | Refresh the page; check the server logs with `docker compose logs gitnexus-server` |
| Web UI shows "Cannot connect to server" | Ensure `gitnexus-server` is healthy: `docker compose ps` |
