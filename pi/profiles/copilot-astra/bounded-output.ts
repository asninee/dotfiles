import { randomUUID } from "node:crypto";
import {
  lstatSync,
  mkdtempSync,
  renameSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { basename, dirname, join, resolve } from "node:path";

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// Per model-facing result, including the recovery notice. Images aren't text.
export const MAX_BYTES = 8192;

function preview(bytes: Buffer, notice: string): string {
  const middle = `\n[${notice}]\n`;
  const half = Math.floor((MAX_BYTES - Buffer.byteLength(middle)) / 2);
  if (half <= 0) return "[Output truncated; recovery path too long to display]";
  const head = new TextDecoder("utf8", { ignoreBOM: true }).decode(
    bytes.subarray(0, half),
    { stream: true }
  );
  let start = bytes.length - half;
  while ((bytes[start] & 0xc0) === 0x80) start++;
  return head + middle + bytes.toString("utf8", start);
}

function outputPath(details: unknown): string | undefined {
  if (
    details &&
    typeof details === "object" &&
    "fullOutputPath" in details &&
    typeof details.fullOutputPath === "string"
  ) {
    return details.fullOutputPath;
  }
}

export default function boundedOutput(pi: ExtensionAPI) {
  let directory: string | undefined;
  function destination() {
    directory ??= mkdtempSync(join(resolve(tmpdir()), "pi-tool-output-")); // 0700
    return join(directory, `${randomUUID()}.txt`);
  }

  // Pi 1.10 streams large shell outputs to exclusive 0600 files before tool_result.
  // Timeouts throw and lose details, so retain the last streamed path as well.
  const streaming = new Map<string, string>();
  pi.on("tool_execution_update", (event) => {
    if (event.toolName !== "bash" && event.toolName !== "powershell") return;
    const path = outputPath(event.partialResult?.details);
    if (path) streaming.set(event.toolCallId, path);
  });
  pi.on("tool_execution_end", (event) => {
    streaming.delete(event.toolCallId);
  });

  pi.on("tool_result", (event) => {
    const { toolName, details, content } = event;
    const shell = toolName === "bash" || toolName === "powershell";
    const native =
      shell && (outputPath(details) ?? streaming.get(event.toolCallId));
    // Nested results are program inputs, not transcript messages.
    if (event.parentToolCallId && !native) return;
    let text = content
      .filter((block) => block.type === "text")
      .map((block) => block.text)
      .join("\n");
    if (!native && Buffer.byteLength(text) <= MAX_BYTES) return;
    let structuredContent = event.structuredContent;
    let updatedDetails = details;
    let path: string | undefined;
    try {
      // Never take a file name from command output. Adopt only Pi's own private
      // shell spill, not a second copy of the already truncated display text.
      if (
        native &&
        dirname(native) === resolve(tmpdir()) &&
        new RegExp(`^pi-${toolName}-[a-f0-9]{16}\\.log$`).test(
          basename(native)
        ) &&
        pi
          .getAllTools()
          .some(
            (tool) =>
              tool.name === toolName && tool.sourceInfo.source === "builtin"
          )
      ) {
        const stat = lstatSync(native);
        if (
          !stat.isFile() ||
          stat.uid !== process.getuid?.() ||
          (stat.mode & 0o777) !== 0o600
        ) {
          throw new Error("Unexpected shell spill permissions");
        }
        const moved = destination();
        renameSync(native, moved);
        path = moved;
        text = text.replaceAll(native, () => moved);
        updatedDetails = {
          ...(typeof details === "object" ? details : {}),
          fullOutputPath: path,
        };
        if (
          structuredContent &&
          typeof structuredContent === "object" &&
          "full_output_path" in structuredContent &&
          structuredContent.full_output_path === native
        ) {
          structuredContent = { ...structuredContent, full_output_path: path };
        }
      } else if (
        !event.parentToolCallId &&
        Buffer.byteLength(text) > MAX_BYTES
      ) {
        path = destination();
        writeFileSync(path, text, { flag: "wx", mode: 0o600 });
      } else return;
    } catch {
      // Pi otherwise logs a handler exception and forwards the unbounded result.
      path = undefined;
    }
    const bytes = Buffer.from(text);
    if (bytes.length > MAX_BYTES) {
      text = preview(
        bytes,
        path
          ? `Truncated. Full output until session shutdown: ${path} (read a range or grep)`
          : "Truncated. Could not save private output; rerun with a narrower range."
      );
    }
    const images = content.filter((block) => block.type === "image");
    return {
      content: [{ type: "text" as const, text }, ...images],
      details: updatedDetails,
      structuredContent,
    };
  });

  pi.on("session_shutdown", () => {
    streaming.clear();
    if (directory) rmSync(directory, { recursive: true, force: true });
    directory = undefined;
  });
}
