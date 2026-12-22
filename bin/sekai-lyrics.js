#!/usr/bin/env node
// sekai-lyrics installer: runs the bundled install.sh, which checks the
// environment (Linux, Wayland, git, quickshell, python3) and clones the
// widget from GitHub into ~/.config/quickshell/lyrics-standalone.
"use strict";

const { spawn } = require("child_process");
const path = require("path");

const script = path.join(__dirname, "..", "install.sh");
const child = spawn("bash", [script, ...process.argv.slice(2)], {
  stdio: "inherit",
  env: process.env,
});

child.on("error", (err) => {
  console.error(`sekai-lyrics: failed to run install.sh: ${err.message}`);
  process.exit(1);
});

child.on("close", (code, signal) => {
  if (signal) {
    process.kill(process.pid, signal);
  } else {
    process.exit(code === null ? 1 : code);
  }
});
