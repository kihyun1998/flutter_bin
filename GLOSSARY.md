# flutter_bin

Reads the metadata a desktop binary carries (a Windows version resource, a macOS bundle's `Info.plist`) and hands it to the caller as the source states it.

## Language

**Absent value**:
A metadata value the source does not carry at all. It is reported as no value, never as an **Empty value**.
_Avoid_: missing, blank, not available

**Empty value**:
A metadata value the source carries and states as the empty string. It is distinct from an **Absent value**.
_Avoid_: blank, unset
