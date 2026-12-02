import fs from "node:fs";

// The version string preserves build numbers above the 16-bit limit of VS_FIXEDFILEINFO.
export function readPeFileVersion(exePath) {
	let fd = -1;
	try {
		fd = fs.openSync(exePath, "r");
		const hdr = Buffer.alloc(4096);
		const nHdr = fs.readSync(fd, hdr, 0, hdr.length, 0);
		if (nHdr < 0x40 || hdr[0] !== 0x4d || hdr[1] !== 0x5a) return null;
		const peOff = hdr.readUInt32LE(0x3c);
		let peBuf;
		if (peOff + 264 <= nHdr) {
			peBuf = hdr.subarray(peOff);
		} else {
			peBuf = Buffer.alloc(512);
			if (fs.readSync(fd, peBuf, 0, peBuf.length, peOff) < 160) return null;
		}
		if (peBuf.readUInt32LE(0) !== 0x00004550) return null; // "PE\0\0"
		const numSections = peBuf.readUInt16LE(6);
		const optSize = peBuf.readUInt16LE(20);
		const optMagic = peBuf.readUInt16LE(24);
		if (numSections === 0 || numSections > 128) return null;
		const ddOffset = optMagic === 0x20b ? 24 + 112 : 24 + 96; // PE32+ vs PE32
		const rsrcRva = peBuf.readUInt32LE(ddOffset + 2 * 8);
		const rsrcSize = peBuf.readUInt32LE(ddOffset + 2 * 8 + 4);
		if (!rsrcRva || !rsrcSize) return null;
		const secTableOff = peOff + 24 + optSize;
		const secBuf = Buffer.alloc(numSections * 40);
		if (fs.readSync(fd, secBuf, 0, secBuf.length, secTableOff) < secBuf.length) return null;
		let rsrcFileOff = -1;
		let rsrcSecRva = 0;
		let rsrcSecRawPtr = 0;
		for (let i = 0; i < numSections; i += 1) {
			const o = i * 40;
			const vSize = secBuf.readUInt32LE(o + 8);
			const vAddr = secBuf.readUInt32LE(o + 12);
			const rawSize = secBuf.readUInt32LE(o + 16);
			const rawPtr = secBuf.readUInt32LE(o + 20);
			if (rsrcRva >= vAddr && rsrcRva < vAddr + Math.max(vSize, rawSize)) {
				rsrcSecRva = vAddr;
				rsrcSecRawPtr = rawPtr;
				rsrcFileOff = rawPtr + (rsrcRva - vAddr);
				break;
			}
		}
		if (rsrcFileOff < 0) return null;
		const readAt = (fileOff, len) => {
			if (fileOff < 0) return null;
			const b = Buffer.alloc(len);
			if (fs.readSync(fd, b, 0, len, fileOff) < len) return null;
			return b;
		};
		const walkDir = (dirOff, targetId) => {
			const d = readAt(dirOff, 16);
			if (!d) return null;
			const total = d.readUInt16LE(12) + d.readUInt16LE(14);
			if (total === 0 || total > 4096) return null;
			const entries = readAt(dirOff + 16, total * 8);
			if (!entries) return null;
			for (let i = 0; i < total; i += 1) {
				const nameOrId = entries.readUInt32LE(i * 8);
				const offsetToData = entries.readUInt32LE(i * 8 + 4);
				if (targetId === null || nameOrId === targetId) {
					return { isDir: (offsetToData & 0x80000000) !== 0, off: offsetToData & 0x7fffffff };
				}
			}
			return null;
		};
		const lvl1 = walkDir(rsrcFileOff, 16); // RT_VERSION
		if (!lvl1 || !lvl1.isDir) return null;
		const lvl2 = walkDir(rsrcFileOff + lvl1.off, null);
		if (!lvl2 || !lvl2.isDir) return null;
		const lvl3 = walkDir(rsrcFileOff + lvl2.off, null);
		if (!lvl3 || lvl3.isDir) return null;
		const dataEntry = readAt(rsrcFileOff + lvl3.off, 16);
		if (!dataEntry) return null;
		const dataRva = dataEntry.readUInt32LE(0);
		const dataSize = dataEntry.readUInt32LE(4);
		if (!dataSize || dataSize > 262144) return null;
		const res = readAt(rsrcSecRawPtr + (dataRva - rsrcSecRva), dataSize);
		if (!res) return null;

		const keyBuf = Buffer.from("FileVersion\0", "utf16le");
		let pos = 0;
		while (pos < res.length) {
			const idx = res.indexOf(keyBuf, pos);
			if (idx < 0) break;
			if (idx >= 6) {
				const wType = res.readUInt16LE(idx - 2);
				const wValueLength = res.readUInt16LE(idx - 4);
				if (wType === 1 && wValueLength > 0 && wValueLength < 128) {
					const valOff = (idx + keyBuf.length + 3) & ~3;
					const valEnd = Math.min(res.length, valOff + wValueLength * 2);
					const raw = res.subarray(valOff, valEnd).toString("utf16le").replace(/\0+$/, "").trim();
					if (raw) return raw.split(/\s*[,.]\s*/).join(".");
				}
			}
			pos = idx + 2;
		}
		const sigIdx = res.indexOf(Buffer.from([0xbd, 0x04, 0xef, 0xfe]));
		if (sigIdx >= 0 && sigIdx + 16 <= res.length) {
			const ms = res.readUInt32LE(sigIdx + 8);
			const ls = res.readUInt32LE(sigIdx + 12);
			return `${ms >>> 16}.${ms & 0xffff}.${ls >>> 16}.${ls & 0xffff}`;
		}
		return null;
	} catch {
		return null;
	} finally {
		if (fd >= 0) try { fs.closeSync(fd); } catch {}
	}
}
