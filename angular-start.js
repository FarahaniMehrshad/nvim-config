const crypto = require("node:crypto");
const fs = require("node:fs");
const path = require("node:path");
const { spawn } = require("node:child_process");

let projectRoot = process.cwd();
while (!fs.existsSync(path.join(projectRoot, "angular.json"))) {
  const parent = path.dirname(projectRoot);
  if (parent === projectRoot) {
    console.error("No angular.json found in this folder or its parents.");
    process.exit(1);
  }
  projectRoot = parent;
}

const normalizedRoot = path.resolve(projectRoot).replace(/\\/g, "/").toLowerCase();
const key = crypto.createHash("sha256").update(normalizedRoot, "utf8").digest("hex");
const dataHome = process.env.XDG_DATA_HOME || process.env.LOCALAPPDATA || path.join(process.env.USERPROFILE, "AppData", "Local");
const dataRoot = path.join(dataHome, `${process.env.NVIM_APPNAME || "nvim"}-data`);
const logDir = path.join(dataRoot, "angular-cli-logs");
fs.mkdirSync(logDir, { recursive: true });
const logPath = path.join(logDir, `${key}.log`);
const logFd = fs.openSync(logPath, "w");

console.log(`Running npm run start in ${projectRoot}`);
console.log(`Compiler output is logged for Neovim quickfix at ${logPath}`);

const child = spawn("npm.cmd", ["run", "start"], {
  cwd: projectRoot,
  shell: true,
  stdio: ["inherit", "pipe", "pipe"],
});

function mirror(stream) {
  stream.on("data", (chunk) => {
    fs.writeSync(logFd, chunk);
    process.stdout.write(chunk);
  });
}

mirror(child.stdout);
mirror(child.stderr);

child.on("error", (error) => {
  const message = Buffer.from(`${error.message}\n`, "utf8");
  fs.writeSync(logFd, message);
  process.stderr.write(message);
});

child.on("close", (code) => {
  fs.closeSync(logFd);
  process.exitCode = code ?? 1;
});