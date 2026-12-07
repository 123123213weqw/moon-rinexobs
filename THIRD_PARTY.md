# Sources and licensing

The MoonBit implementation is independently written and released under Apache-2.0.

- The RINEX 3.04 syntax and observation records are based on the IGS / RTCM specification dated November 23, 2018. The specification is an interoperability reference. [Official specification](https://files.igs.org/pub/data/format/rinex304.pdf)
- GeoRinex 1.16.2 is used only as an independent test reader. It is MIT licensed. Code from its parser is not included in the production library. [GeoRinex](https://github.com/geospace-code/georinex)
- Observation fixtures come from the GeoRinex repository at revision `8d1210a0f1ada71ff7b8d0484cfaf22ff154a38e`. Its MIT distribution license is included at `examples/LICENSE-GEORINEX.txt`. The gAGE sample retains its author/agency comments. The CEDA sample is a byte-preserving header and first 64-epoch excerpt. [Exact sources and hashes](examples/SOURCES.json)

Raw stored observations, metadata preservation and field-based reports form the production library. Reference-reader tests are documented independently from the API's supported format scope.
