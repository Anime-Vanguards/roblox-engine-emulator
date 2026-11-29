//! A Sound's length from its asset's bytes: the sample frames a client plays, at the stream's rate.
//!
//! Roblox delivers sounds as Ogg Vorbis: one logical stream, at the rate it was uploaded with (44.1, 48 and 96 kHz seen; every
//! audio object in a client's HTTP cache, 117 of them, and six of a game's own sounds fetched by id were Ogg Vorbis, 2026-11-29). A
//! client's TimeLength is the stream's playable frames over its rate, in double precision: measured exactly (to the bit, `%.17g`)
//! on a 0.747 client and server for 16 streams, own tones of 100 to 576,007 frames at 22.05 to 96 kHz, mono and stereo, a
//! single-page stream whose end granule trims it and one whose granules sit past what its packets hold, and the six game sounds.
//! The playable frames are what the packets decode to with the stream's start and end trims applied: the end granule's count for
//! a stream starting at 0 (every one Roblox delivered), the packets' own count where the end granule asks for more than they hold.
//!
//! Read with Symphonia's Ogg demuxer, which walks the pages and packets and works out each packet's frames from the Vorbis
//! headers' block sizes, without decoding the audio. Anything else (another container, Opus or FLAC in Ogg, several logical
//! streams, a stream that does not read to its end) has no length here: such a sound stays unloaded and says why, rather than
//! taking a length the client may not give it.

use std::{
    collections::HashMap,
    io::Cursor,
    path::{Path, PathBuf},
    sync::Mutex,
};

use symphonia::core::{
    codecs::{CodecParameters, audio::well_known::CODEC_ID_VORBIS},
    formats::{FormatOptions, FormatReader},
    io::{MediaSourceStream, MediaSourceStreamOptions},
};

use crate::files;

/// A stream's playable sample frames and its rate.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Length {
    pub frames: u64,
    pub rate: u32,
}

impl Length {
    /// TimeLength: frames over the rate, in double precision (measured: the client's value to the bit).
    pub fn seconds(self) -> f64 {
        self.frames as f64 / f64::from(self.rate)
    }
}

/// The length of the sound in `bytes`, or why there is none.
pub fn read(bytes: Vec<u8>) -> Result<Length, String> {
    if !bytes.starts_with(b"OggS") {
        return Err(format!("not an Ogg stream ({}), which is all Roblox delivers sounds as", kind_of(&bytes)));
    }
    let source = MediaSourceStream::new(Box::new(Cursor::new(bytes)), MediaSourceStreamOptions::default());
    let mut reader = symphonia::default::formats::OggReader::try_new(source, FormatOptions::default()).map_err(|error| format!("an Ogg stream that does not read: {error}"))?;
    let [track] = reader.tracks() else {
        return Err(format!("an Ogg file of {} logical streams, where Roblox delivers one", reader.tracks().len()));
    };
    let (id, rate) = match &track.codec_params {
        Some(CodecParameters::Audio(audio)) if audio.codec == CODEC_ID_VORBIS => match audio.sample_rate {
            Some(rate) if rate > 0 => (track.id, rate),
            _ => return Err("an Ogg Vorbis stream without a sample rate".to_string()),
        },
        Some(CodecParameters::Audio(_)) => return Err("an Ogg stream of a codec other than Vorbis, which is all Roblox delivers".to_string()),
        _ => return Err("an Ogg stream that holds no audio".to_string()),
    };
    // (each packet's frames with the stream's start and end trims applied: Packet::dur)
    let mut frames: u64 = 0;
    loop {
        match reader.next_packet() {
            Ok(Some(packet)) if packet.track_id == id => frames = frames.checked_add(packet.dur.get()).ok_or("an Ogg stream too long to count")?,
            Ok(Some(_)) => {}
            Ok(None) => break,
            Err(error) => return Err(format!("an Ogg stream that does not read to its end: {error}")),
        }
    }
    Ok(Length { frames, rate })
}

/// What `bytes` look like, for a refusal.
fn kind_of(bytes: &[u8]) -> &'static str {
    match bytes {
        [b'I', b'D', b'3', ..] => "MP3",
        [0xFF, second, ..] if second & 0xE0 == 0xE0 => "MPEG audio",
        [b'R', b'I', b'F', b'F', _, _, _, _, b'W', b'A', b'V', b'E', ..] => "WAVE",
        [b'f', b'L', b'a', b'C', ..] => "FLAC",
        _ => "unknown bytes",
    }
}

/// What a file's bytes were read as, per process, by file and stamp (a warm `ree serve` reads each sound once). Only lengths
/// are kept: a file that did not read is read again next time.
static KEPT: Mutex<Option<HashMap<PathBuf, (files::Stamp, Length)>>> = Mutex::new(None);

/// The length of the sound in file `path`, read once per process while the file is unchanged.
pub fn of_file(path: &Path) -> Result<Length, String> {
    files::note(path);
    let stamp = files::stamp(path).ok_or_else(|| format!("{}: not found", path.display()))?;
    if let Some((kept, length)) = KEPT.lock().unwrap().get_or_insert_with(HashMap::new).get(path)
        && *kept == stamp
    {
        return Ok(*length);
    }
    let bytes = std::fs::read(path).map_err(|error| format!("{}: {error}", path.display()))?;
    let length = read(bytes)?;
    KEPT.lock().unwrap().get_or_insert_with(HashMap::new).insert(path.to_path_buf(), (stamp, length));
    Ok(length)
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Own tones (ffmpeg's libvorbis, sine 440 Hz) and the frames a 0.747 client and server gave them (TimeLength x rate, exact):
    /// tests/data/sounds/*.ogg
    #[test]
    #[allow(clippy::excessive_precision)] // (the client's TimeLength as `%.17g` printed it)
    fn lengths_are_the_frames_a_client_plays() {
        let data = Path::new(env!("CARGO_MANIFEST_DIR")).join("tests").join("data").join("sounds");
        for (file, frames, rate, seconds) in [
            ("odd_44k_mono.ogg", 12345, 44100, 0.27993197278911564),
            ("odd_48k_stereo.ogg", 50001, 48000, 1.0416875000000001),
            ("odd_22k_mono.ogg", 7777, 22050, 0.35269841269841268),
            ("tiny_44k_mono.ogg", 100, 44100, 0.0022675736961451248),
            ("half_44k_mono.ogg", 22050, 44100, 0.5),
            // (granules 1000 past what the one page's packets hold: the client plays the packets' 12864)
            ("shifted_44k_mono.ogg", 12864, 44100, 0.29170068027210883),
        ] {
            let length = read(std::fs::read(data.join(file)).unwrap()).unwrap();
            assert_eq!(length, Length { frames, rate }, "{file}");
            assert_eq!(length.seconds().to_bits(), f64::to_bits(seconds), "{file}");
        }
    }

    #[test]
    fn other_bytes_have_no_length() {
        for (bytes, why) in [
            (b"ID3\x04\0\0\0\0\0\0".to_vec(), "MP3"),
            (b"RIFF\0\0\0\0WAVEfmt ".to_vec(), "WAVE"),
            (b"OggS\0\x02".to_vec(), "does not read"),
            (Vec::new(), "unknown bytes"),
        ] {
            let error = read(bytes).unwrap_err();
            assert!(error.contains(why), "{error}");
        }
    }
}
