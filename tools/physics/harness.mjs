// The names the capture harness reads and writes: the internal program that runs Roblox for the captures (capture.mjs
// starts it). The boards in this repository were captured against Roblox with it; the public tree names its interface
// generically and cannot capture.
export const HARNESS_ENV = "CAPTURE_HARNESS";
export const HARNESS_FOLDER = "__CaptureHarness";
export const HARNESS_FILES = ["harness_bootstrap.dll", "harness_launch.exe"];
