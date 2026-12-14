"""Keep only the courier locomotion clips in the CC0 source GLB."""

import argparse
import json
import struct
from pathlib import Path

CLIPS = {
    "CharacterArmature|Idle_Neutral": "idle",
    "CharacterArmature|Walk": "walk",
    "CharacterArmature|Run": "run",
}


def pack_chunk(chunk_type, data, padding):
    data += padding * (-len(data) % 4)
    return struct.pack("<I4s", len(data), chunk_type) + data


def optimize(source):
    magic, version, file_length, meta_length, meta_type = struct.unpack_from("<4sIII4s", source)
    if (magic, version, file_length, meta_type) != (b"glTF", 2, len(source), b"JSON"):
        raise ValueError("Expected a glTF 2.0 binary model")
    meta_end = 20 + meta_length
    model = json.loads(source[20:meta_end])
    binary_length, binary_type = struct.unpack_from("<I4s", source, meta_end)
    if binary_type != b"BIN\0" or len(model["buffers"]) != 1:
        raise ValueError("Expected one embedded binary buffer")
    binary = source[meta_end + 8:meta_end + 8 + binary_length]

    model["animations"] = [clip for clip in model["animations"] if clip["name"] in CLIPS]
    if len(model["animations"]) != len(CLIPS):
        raise ValueError("Source is missing a required locomotion clip")
    for clip in model["animations"]:
        clip["name"] = CLIPS[clip["name"]]

    # The source model uses regular, non-sparse accessors, with no image or extension buffers.
    if model.get("extensionsUsed") or model.get("images") or any("sparse" in a for a in model["accessors"]):
        raise ValueError("Unexpected accessory buffers in source model")
    references = []
    for mesh in model["meshes"]:
        for primitive in mesh["primitives"]:
            references.append((primitive, "indices"))
            references.extend((primitive["attributes"], key) for key in primitive["attributes"])
    references.extend((skin, "inverseBindMatrices") for skin in model["skins"])
    for clip in model["animations"]:
        for sampler in clip["samplers"]:
            references.extend([(sampler, "input"), (sampler, "output")])

    indices = sorted({holder[key] for holder, key in references})
    mapping = {old: new for new, old in enumerate(indices)}
    model["accessors"] = [model["accessors"][old] for old in indices]
    for holder, key in references:
        holder[key] = mapping[holder[key]]

    indices = sorted({accessor["bufferView"] for accessor in model["accessors"]})
    mapping = {old: new for new, old in enumerate(indices)}
    model["bufferViews"] = [model["bufferViews"][old] for old in indices]
    for accessor in model["accessors"]:
        accessor["bufferView"] = mapping[accessor["bufferView"]]
    compact = bytearray()
    for view in model["bufferViews"]:
        start = view.get("byteOffset", 0)
        compact.extend(b"\0" * (-len(compact) % 4))
        view["byteOffset"] = len(compact)
        compact.extend(binary[start:start + view["byteLength"]])
    model["buffers"][0]["byteLength"] = len(compact)
    chunks = pack_chunk(b"JSON", json.dumps(model, separators=(",", ":")).encode(), b" ")
    chunks += pack_chunk(b"BIN\0", bytes(compact), b"\0")
    return struct.pack("<4sII", b"glTF", 2, 12 + len(chunks)) + chunks


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.write_bytes(optimize(args.source.read_bytes()))
