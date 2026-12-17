"""GDB pretty-printers for Valk (--debug builds).

Usage:
    (gdb) source /path/to/valk/tools/debug/valk_gdb.py

Or add that line to ~/.gdbinit.
"""

import gdb

MAX_ELEMENTS = 128
MAX_STRING_BYTES = 256


def _ptr_size():
    return gdb.lookup_type("void").pointer().sizeof


def _align_up(value, align):
    if align <= 1:
        return value
    return ((value + align - 1) // align) * align


def _strip_typedefs(t):
    return t.strip_typedefs()


def _type_name(t):
    t = _strip_typedefs(t)
    if t.tag:
        return t.tag
    if t.name:
        return t.name
    return str(t)


def _read_bytes(addr, length, limit=MAX_STRING_BYTES):
    if addr == 0 or length <= 0:
        return b"", False
    n = min(int(length), limit)
    inf = gdb.selected_inferior()
    mem = bytes(inf.read_memory(addr, n))
    return mem, int(length) > limit


def _format_bytes_preview(raw, truncated):
    try:
        text = raw.decode("utf-8")
        if all(ch.isprintable() or ch in "\t\r\n" for ch in text):
            escaped = (
                text.replace("\\", "\\\\")
                .replace('"', '\\"')
                .replace("\n", "\\n")
                .replace("\r", "\\r")
                .replace("\t", "\\t")
            )
            suffix = "..." if truncated else ""
            return f'"{escaped}{suffix}"'
    except UnicodeDecodeError:
        pass
    hex_str = " ".join(f"{b:02x}" for b in raw[:32])
    if len(raw) > 32 or truncated:
        hex_str += " ..."
    return f"[{hex_str}]"


def _array_elements(arr_val):
    """Yield gdb.Value elements from a dereferenced Array[T] struct."""
    length = int(arr_val["length"])
    data = arr_val["data"]
    addr = int(data)
    if length <= 0 or addr == 0:
        return
    elem_type = _strip_typedefs(data.type).target()
    elem_size = elem_type.sizeof
    if elem_size <= 0:
        return
    align = getattr(elem_type, "alignof", 1) or 1
    header = _align_up(_ptr_size(), align)
    elem_ptr_type = elem_type.pointer()
    base = addr + header
    limit = min(length, MAX_ELEMENTS)
    for i in range(limit):
        ptr = gdb.Value(base + i * elem_size).cast(elem_ptr_type)
        yield i, ptr.dereference()


class ValkStringPrinter:
    def __init__(self, val):
        self.val = val

    def to_string(self):
        length = int(self.val["length"])
        addr = int(self.val["data"])
        if length == 0:
            return '""'
        if addr == 0:
            return f"<null String len={length}>"
        raw, truncated = _read_bytes(addr, length)
        return _format_bytes_preview(raw, truncated)


class ValkSlicePrinter:
    def __init__(self, val, name):
        self.val = val
        self.name = name

    def _is_byte_slice(self):
        data_type = _strip_typedefs(self.val["data"].type)
        if data_type.code != gdb.TYPE_CODE_PTR:
            return False
        target = _strip_typedefs(data_type.target())
        return target.sizeof == 1 and target.name in ("char", "u8")

    def to_string(self):
        length = int(self.val["length"])
        addr = int(self.val["data"])
        if self._is_byte_slice():
            if length == 0:
                return f'{self.name}(len=0) = ""'
            if addr == 0:
                return f"{self.name}(null, len={length})"
            raw, truncated = _read_bytes(addr, length)
            return f"{self.name}(len={length}) = {_format_bytes_preview(raw, truncated)}"
        return f"{self.name}(len={length})"

    def children(self):
        if self._is_byte_slice():
            return
        length = int(self.val["length"])
        data = self.val["data"]
        addr = int(data)
        if length <= 0 or addr == 0:
            return
        elem_type = _strip_typedefs(data.type).target()
        elem_size = elem_type.sizeof
        if elem_size <= 0:
            return
        elem_ptr_type = elem_type.pointer()
        limit = min(length, MAX_ELEMENTS)
        for i in range(limit):
            ptr = gdb.Value(addr + i * elem_size).cast(elem_ptr_type)
            yield f"[{i}]", ptr.dereference()

    def display_hint(self):
        return None if self._is_byte_slice() else "array"


class ValkByteBufferPrinter:
    def __init__(self, val, is_ptr=False):
        self.val = val
        self.is_ptr = is_ptr

    def to_string(self):
        if self.is_ptr:
            if int(self.val) == 0:
                return "null"
            obj = self.val.dereference()
        else:
            obj = self.val
        length = int(obj["length"])
        cap = int(obj["size"])
        addr = int(obj["data"])
        if length == 0:
            return f'ByteBuffer(len=0, cap={cap}) = ""'
        if addr == 0:
            return f"ByteBuffer(len={length}, cap={cap}, data=null)"
        raw, truncated = _read_bytes(addr, length)
        return f"ByteBuffer(len={length}, cap={cap}) = {_format_bytes_preview(raw, truncated)}"


class ValkArrayPrinter:
    def __init__(self, val, name, is_ptr=False):
        self.val = val
        self.name = name
        self.is_ptr = is_ptr

    def _obj(self):
        if self.is_ptr:
            if int(self.val) == 0:
                return None
            return self.val.dereference()
        return self.val

    def to_string(self):
        obj = self._obj()
        if obj is None:
            return "null"
        length = int(obj["length"])
        return f"{self.name}(len={length})"

    def children(self):
        obj = self._obj()
        if obj is None:
            return
        for i, elem in _array_elements(obj):
            yield f"[{i}]", elem

    def display_hint(self):
        return "array" if self._obj() is not None else None


class ValkMapPrinter:
    def __init__(self, val, name, is_ptr=False):
        self.val = val
        self.name = name
        self.is_ptr = is_ptr

    def _obj(self):
        if self.is_ptr:
            if int(self.val) == 0:
                return None
            return self.val.dereference()
        return self.val

    def to_string(self):
        obj = self._obj()
        if obj is None:
            return "null"
        entries_ptr = obj["entries"]
        if int(entries_ptr) == 0:
            return f"{self.name}(len=0)"
        total = int(entries_ptr.dereference()["length"])
        holes = int(obj["holes"])
        return f"{self.name}(len={max(0, total - holes)})"

    def children(self):
        obj = self._obj()
        if obj is None:
            return
        entries_ptr = obj["entries"]
        if int(entries_ptr) == 0:
            return
        hole_set = set()
        if int(obj["holes"]) > 0:
            hm_ptr = obj["hole_marks"]
            if int(hm_ptr) != 0:
                for i, mark in _array_elements(hm_ptr.dereference()):
                    if bool(mark):
                        hole_set.add(i)
        shown = 0
        for i, entry in _array_elements(entries_ptr.dereference()):
            if i in hole_set:
                continue
            yield f"k{shown}", entry["key"]
            yield f"v{shown}", entry["value"]
            shown += 1
            if shown >= MAX_ELEMENTS:
                break

    def display_hint(self):
        return "map" if self._obj() is not None else None


class ValkNamedUnionPrinter:
    def __init__(self, val, name):
        self.val = val
        self.name = name

    def _active_variant(self):
        tag_val = self.val["$tag"]
        tag_name = str(tag_val)
        if "::" in tag_name:
            tag_name = tag_name.split("::")[-1]
        return tag_name

    def _payload(self, tag_name):
        t = _strip_typedefs(self.val.type)
        has_payload = any(f.name == "$payload" for f in t.fields())
        if not has_payload:
            return None
        payload = self.val["$payload"]
        pt = _strip_typedefs(payload.type)
        for f in pt.fields():
            if f.name == tag_name:
                return payload[tag_name]
        return None

    def to_string(self):
        tag_name = self._active_variant()
        payload = self._payload(tag_name)
        if payload is None:
            return f"{self.name}.{tag_name}"
        return f"{self.name}.{tag_name}({payload})"


def _has_fields(t, required):
    names = {f.name for f in t.fields()}
    return all(r in names for r in required)


def _lookup_struct_printer(val, struct_type, is_ptr):
    name = _type_name(struct_type)
    if not name:
        return None
    if not is_ptr and name == "String" and _has_fields(struct_type, ("data", "length")):
        return ValkStringPrinter(val)
    if name == "ByteBuffer" and _has_fields(struct_type, ("data", "size", "length")):
        return ValkByteBufferPrinter(val, is_ptr=is_ptr)
    if name.startswith("Array[") and _has_fields(struct_type, ("data", "size", "length")):
        return ValkArrayPrinter(val, name, is_ptr=is_ptr)
    if (name.startswith("Map[") or name.startswith("HashMap[")) and _has_fields(
        struct_type, ("entries", "holes")
    ):
        return ValkMapPrinter(val, name, is_ptr=is_ptr)
    if not is_ptr and "&[" in name and _has_fields(struct_type, ("data", "length")):
        return ValkSlicePrinter(val, name)
    if not is_ptr and _has_fields(struct_type, ("$tag",)):
        tag_field = next((f for f in struct_type.fields() if f.name == "$tag"), None)
        if tag_field is not None and _strip_typedefs(tag_field.type).code == gdb.TYPE_CODE_ENUM:
            return ValkNamedUnionPrinter(val, name)
    return None


def valk_lookup(val):
    t = _strip_typedefs(val.type)
    if t.code == gdb.TYPE_CODE_STRUCT:
        return _lookup_struct_printer(val, t, is_ptr=False)
    if t.code == gdb.TYPE_CODE_PTR:
        target = _strip_typedefs(t.target())
        if target.code == gdb.TYPE_CODE_STRUCT:
            return _lookup_struct_printer(val, target, is_ptr=True)
    return None


def register_valk_printers(objfile=None):
    printers = objfile.pretty_printers if objfile is not None else gdb.pretty_printers
    # Avoid duplicate registrations when re-sourcing.
    printers[:] = [p for p in printers if getattr(p, "__name__", "") != "valk_lookup"]
    printers.append(valk_lookup)


register_valk_printers()
