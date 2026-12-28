#!/usr/bin/env python3
"""Copy a few bank 0 presets, with everything they use, into a smaller SF2 file.

usage: extract_soundfont.py SOURCE.sf2 OUTPUT.sf2 PROGRAM [PROGRAM ...]
"""
import struct
import sys

FORMATS = {
    "phdr": "<20sHHHIII", "pbag": "<HH", "pmod": "<HHhHH", "pgen": "<HH",
    "inst": "<20sH", "ibag": "<HH", "imod": "<HHhHH", "igen": "<HH",
    "shdr": "<20sIIIIIBbHH",
}
INSTRUMENT, SAMPLE_ID = 41, 53  # generators that point to an instrument or a sample
SAMPLE_GAP = bytes(46 * 2)  # silence the format requires after each sample


def read_chunks(data, start, end):
    chunks = {}
    while start < end:
        tag, size = struct.unpack_from("<4sI", data, start)
        if tag == b"LIST":
            chunks.update(read_chunks(data, start + 12, start + 8 + size))
        else:
            chunks[tag.decode()] = data[start + 8:start + 8 + size]
        start += 8 + size + size % 2
    return chunks


def chunk(tag, body):
    return struct.pack("<4sI", tag.encode(), len(body)) + body + bytes(len(body) % 2)


def copy_zones(first, last, bags, mods, gens, out_bags, out_mods, out_gens, link, remap):
    for zone in range(first, last):
        out_bags.append((len(out_gens), len(out_mods)))
        out_mods += mods[bags[zone][1]:bags[zone + 1][1]]
        for operator, amount in gens[bags[zone][0]:bags[zone + 1][0]]:
            out_gens.append((operator, remap(amount) if operator == link else amount))


def extract(data, programs):
    chunks = read_chunks(data, 12, len(data))
    src = {name: list(struct.iter_unpack(fmt, chunks[name])) for name, fmt in FORMATS.items()}
    out = {name: [] for name in FORMATS}
    instruments, samples, audio = [], [], bytearray()

    def index_in(items):
        def remap(old):
            if old not in items:
                items.append(old)
            return items.index(old)
        return remap

    for program in programs:
        i = next(i for i, p in enumerate(src["phdr"][:-1]) if p[1] == program and p[2] == 0)
        preset = src["phdr"][i]
        out["phdr"].append(preset[:3] + (len(out["pbag"]),) + preset[4:])
        copy_zones(preset[3], src["phdr"][i + 1][3], src["pbag"], src["pmod"], src["pgen"],
                   out["pbag"], out["pmod"], out["pgen"], INSTRUMENT, index_in(instruments))
    for i in instruments:
        name, first = src["inst"][i]
        out["inst"].append((name, len(out["ibag"])))
        copy_zones(first, src["inst"][i + 1][1], src["ibag"], src["imod"], src["igen"],
                   out["ibag"], out["imod"], out["igen"], SAMPLE_ID, index_in(samples))
    for i in samples:
        name, start, end, loop_start, loop_end, rate, key, tune, _, kind = src["shdr"][i]
        if kind != 1:
            sys.exit(f"sample {name!r} is not mono, which this script does not handle")
        shift = len(audio) // 2 - start
        audio += chunks["smpl"][start * 2:end * 2] + SAMPLE_GAP
        out["shdr"].append((name, start + shift, end + shift, loop_start + shift,
                            loop_end + shift, rate, key, tune, 0, kind))

    # Every table ends with a terminal record.
    out["phdr"].append((b"EOP", 0, 0, len(out["pbag"]), 0, 0, 0))
    out["pbag"].append((len(out["pgen"]), len(out["pmod"])))
    out["pmod"].append((0,) * 5)
    out["pgen"].append((0, 0))
    out["inst"].append((b"EOI", len(out["ibag"])))
    out["ibag"].append((len(out["igen"]), len(out["imod"])))
    out["imod"].append((0,) * 5)
    out["igen"].append((0, 0))
    out["shdr"].append((b"EOS",) + (0,) * 9)

    info = b"".join(chunk(t, b) for t, b in chunks.items() if t[0] == "I" or t in ("ifil", "isng"))
    tables = b"".join(
        chunk(name, b"".join(struct.pack(fmt, *record) for record in out[name]))
        for name, fmt in FORMATS.items())
    return chunk("RIFF", b"sfbk" + chunk("LIST", b"INFO" + info)
                 + chunk("LIST", b"sdta" + chunk("smpl", bytes(audio)))
                 + chunk("LIST", b"pdta" + tables))


if __name__ == "__main__":
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    with open(sys.argv[1], "rb") as source:
        result = extract(source.read(), [int(p) for p in sys.argv[3:]])
    with open(sys.argv[2], "wb") as target:
        target.write(result)
