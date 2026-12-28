# Aegis and Lintel · material trial

Original Oath maps on the left, candidate on the right. Offline Blender Cycles comparisons. Same geometry, UVs, three area lights, view, exposure and tone curve within each pair. No bloom. The original map set is 256² and the candidate is 512², so this measures the entire replacement including resolution. The original eight PNGs were reproduced and checked against the exact Oath Git blobs.

## Aegis · 5 → 8/10

![Close comparison](AegisPair.jpg)

![Combat-size proxy](AegisDistance.png)

[Static armor FBX](Aegis.fbx) · 2,230 source vertices · 4,416 triangles · one material

Blue-black steel, stepped feather inlay and polished perimeter bands replace the orange plate. The central wing reads even at 128 px. The stacked shoulder patterns compete with the crest up close, and broad metal panels have a few hot speckles. Recommend a single private prop test. This mesh is a front armor study without a fitted body, skin weights or rig. It cannot replace a playable character.

## Lintel · 6 → 7/10

![Close comparison](LintelPair.jpg)

![Lobby-size proxy](LintelDistance.png)

[Static gateway FBX](Lintel.fbx) · 1,254 source vertices · 2,416 triangles · one material

The wedge joints now read independently of the ornament. A carved key, interlace belts and darker lower edges help the gateway carry a coherent silhouette. Corner losses are modeled and shallow chips use the normal map. Repetition remains obvious on the supports. The finer lines lose definition in the distance image. Test one threshold before repeating it across a hall.

These are strict self-grades. Neither example meets a 9/10 production bar. The 128 px panels are filtered reductions of the 512 px renders, not measured Roblox cameras or mobile mip behavior.

## Studio recipe for a future authorized test

Import each FBX individually as a static MeshPart. Inspect scale, orientation, face normals and UVs before saving. Assign one SurfaceAppearance per mesh. Keep tint white, Reflectance zero and avoid an extra color texture on the MeshPart. The FBXs intentionally contain no external asset bindings.

| Property | Interpretation | Armor | Gateway |
|---|---|---|---|
| ColorMap | sRGB pigment | [Color](AegisColor.png) | [Color](LintelColor.png) |
| NormalMap | non-color, +Y tangent RGB | [Normal](AegisNormal.png) | [Normal](LintelNormal.png) |
| RoughnessMap | non-color, white rough | [Roughness](AegisRoughness.png) | [Roughness](LintelRoughness.png) |
| MetalnessMap | non-color, white metal | [Metalness](AegisMetalness.png) | [Metalness](LintelMetalness.png) |

After explicit import approval, use the matching image references for all four channels. The stone metalness image is uniformly black by design. Verify gilding versus carved grooves under a moving side light and check reflections at low graphics settings. Review bevel seams from above and behind. Do not use the gateway mesh as an automatic solid collision hull across the opening. No IDs, uploads, collision changes or Studio tests are part of this pilot.

## Budget and checks

One shared four-channel atlas set per grouped piece. Each texture is 512×512 and 8 bits per channel. RGB color and normal, grayscale roughness and metalness. Raw channel data is 2 MiB per piece before mipmaps, about 2.67 MiB with a complete mip chain at these channel widths. Roblox runtime formats and GPU residency may differ. PNG payloads are 581,707 bytes for armor and 754,189 bytes for stone.

[SHA-256 manifest](SHA256SUMS) covers all exported binaries. Sizes in bytes.

| File | Bytes |
|---|---:|
| Aegis.fbx | 299164 |
| AegisPair.jpg | 127469 |
| AegisDistance.png | 31451 |
| AegisColor.png | 208047 |
| AegisNormal.png | 243337 |
| AegisRoughness.png | 116789 |
| AegisMetalness.png | 13534 |
| Lintel.fbx | 125052 |
| LintelPair.jpg | 108891 |
| LintelDistance.png | 28821 |
| LintelColor.png | 295593 |
| LintelNormal.png | 332135 |
| LintelRoughness.png | 126127 |
| LintelMetalness.png | 334 |

Both FBX binaries parsed with Blender's FBX reader. Assertions check a single geometry and material, matching triangle counts, UV, normal and tangent layers, positive geometric area, UV bounds and nonzero UV triangle areas. Deliberate reuse of four trimmed UV regions includes overlapping repeated islands. Do not bake unique lightmaps into those UVs. Decoded tangent normals have positive Z and length error below 0.008. Channel checks cover roughness variance, nonzero metal on armor and zero on stone.

## Rebuild

Run **python3 build.py** here with Blender 4.3.2 on PATH, Python, NumPy, SciPy and Pillow. Keep the original Oath PNGs in the parent folder. Use **sha256sum -c SHA256SUMS** on the committed outputs before rebuilding. Export timestamps and samples can change across builds.

- **fields.py** builds an editable Blender graph of three UV noise frequencies, combines them into RGB and bakes emission into a float buffer. This is mask data only.
- **build.py** combines the fields with original vector ornaments, distance masks, edge wear and height gradients. This follows the procedural mask layering approach of [Material Maker](https://github.com/RodZill4/material-maker). No third-party textures, nodes, bundled art or external executable from that project are included.
- **model.py** builds closed beveled components and shared UVs, exports via Blender's FBX encoder and creates a Principled material. Color is decoded from sRGB before entering a linear buffer. A tangent Normal Map node consumes the vector texture. The comparison uses a plane with a perfect mirror shader as an orthographic collector, with a 24-sample combined Cycles bake into memory. This preserves a locked view without relying on file output from Blender. Fine sampling noise remains visible. The two scene generators start from empty scenes. Run in fresh Blender processes only.

The cloud run used in-memory streams and the original generator to supply byte-verified baseline PNGs. Only this folder belongs to the trial.
