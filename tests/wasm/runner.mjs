import fs from "node:fs";
import crypto from "node:crypto";

const wasmPath = process.argv[2];
if (!wasmPath) {
    console.error("Usage: node runner.mjs <file.wasm>");
    process.exit(2);
}

const bytes = fs.readFileSync(wasmPath);
const mod = new WebAssembly.Module(bytes);
let memory;

const inst = new WebAssembly.Instance(mod, {
    env: {
        valk_wasm_write(fd, ptr, len) {
            const buf = Buffer.from(memory.buffer, Number(ptr), Number(len));
            if (fd === 2) process.stderr.write(buf);
            else process.stdout.write(buf);
            return BigInt(len);
        },
        valk_wasm_exit(code) {
            process.exit(code);
        },
        valk_wasm_time_ns() {
            return process.hrtime.bigint();
        },
        valk_wasm_random(ptr, len) {
            const dst = new Uint8Array(memory.buffer, Number(ptr), Number(len));
            crypto.randomFillSync(dst);
        },
    },
});

memory = inst.exports.memory;
const code = inst.exports.main(0, 0n);
process.exit(Number(code));
