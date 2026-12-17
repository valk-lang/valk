"""LLDB formatters (summaries + synthetic children) for Valk (--debug builds).

Usage:
    (lldb) command script import /path/to/valk/tools/debug/valk_lldb.py

Or add that line to ~/.lldbinit.
"""

import lldb

MAX_ELEMENTS = 128
MAX_STRING_BYTES = 256


def _align_up(value, align):
    if align <= 1:
        return value
    return ((value + align - 1) // align) * align


def _deref_if_ptr(valobj):
    if valobj.TypeIsPointerType():
        if valobj.GetValueAsUnsigned(0) == 0:
            return None
        return valobj.Dereference()
    return valobj


def _read_bytes(valobj, addr, length, limit=MAX_STRING_BYTES):
    if addr == 0 or length <= 0:
        return b"", False
    n = min(int(length), limit)
    err = lldb.SBError()
    raw = valobj.GetProcess().ReadMemory(addr, n, err)
    if err.Fail() or raw is None:
        return b"", False
    return bytes(raw), int(length) > limit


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


def _array_storage(arr_obj):
    """Return (length, base_addr, elem_type, elem_size) for a dereferenced Array[T]."""
    length = arr_obj.GetChildMemberWithName("length").GetValueAsUnsigned(0)
    data = arr_obj.GetChildMemberWithName("data")
    addr = data.GetValueAsUnsigned(0)
    if length == 0 or addr == 0:
        return 0, 0, None, 0
    elem_type = data.GetType().GetPointeeType()
    elem_size = elem_type.GetByteSize()
    if elem_size == 0:
        return 0, 0, None, 0
    ptr_size = arr_obj.GetTarget().GetAddressByteSize()
    align = max(1, elem_type.GetByteAlign() or 1)
    header = _align_up(ptr_size, align)
    return length, addr + header, elem_type, elem_size


def valk_string_summary(valobj, _dict):
    obj = _deref_if_ptr(valobj)
    if obj is None:
        return "null"
    length = obj.GetChildMemberWithName("length").GetValueAsUnsigned(0)
    addr = obj.GetChildMemberWithName("data").GetValueAsUnsigned(0)
    if length == 0:
        return '""'
    if addr == 0:
        return f"<null String len={length}>"
    raw, truncated = _read_bytes(obj, addr, length)
    return _format_bytes_preview(raw, truncated)


def valk_bytebuffer_summary(valobj, _dict):
    obj = _deref_if_ptr(valobj)
    if obj is None:
        return "null"
    length = obj.GetChildMemberWithName("length").GetValueAsUnsigned(0)
    cap = obj.GetChildMemberWithName("size").GetValueAsUnsigned(0)
    addr = obj.GetChildMemberWithName("data").GetValueAsUnsigned(0)
    if length == 0:
        return f'len=0, cap={cap} ""'
    if addr == 0:
        return f"len={length}, cap={cap}, data=null"
    raw, truncated = _read_bytes(obj, addr, length)
    return f"len={length}, cap={cap} {_format_bytes_preview(raw, truncated)}"


def valk_slice_summary(valobj, _dict):
    obj = _deref_if_ptr(valobj)
    if obj is None:
        return "null"
    length = obj.GetChildMemberWithName("length").GetValueAsUnsigned(0)
    data = obj.GetChildMemberWithName("data")
    addr = data.GetValueAsUnsigned(0)
    elem = data.GetType().GetPointeeType()
    if elem.GetByteSize() == 1 and elem.GetName() in ("char", "u8"):
        if length == 0:
            return 'len=0 ""'
        if addr == 0:
            return f"null, len={length}"
        raw, truncated = _read_bytes(obj, addr, length)
        return f"len={length} {_format_bytes_preview(raw, truncated)}"
    return f"len={length}"


def valk_array_summary(valobj, _dict):
    obj = _deref_if_ptr(valobj.GetNonSyntheticValue())
    if obj is None:
        return "null"
    length = obj.GetChildMemberWithName("length").GetValueAsUnsigned(0)
    return f"len={length}"


def valk_map_summary(valobj, _dict):
    obj = _deref_if_ptr(valobj.GetNonSyntheticValue())
    if obj is None:
        return "null"
    entries_ptr = obj.GetChildMemberWithName("entries")
    entries = _deref_if_ptr(entries_ptr)
    if entries is None:
        return "len=0"
    total = entries.GetChildMemberWithName("length").GetValueAsUnsigned(0)
    holes = obj.GetChildMemberWithName("holes").GetValueAsUnsigned(0)
    return f"len={max(0, total - holes)}"


def valk_union_summary(valobj, _dict):
    obj = _deref_if_ptr(valobj)
    if obj is None:
        return "null"
    tag = obj.GetChildMemberWithName("$tag")
    if not tag.IsValid():
        return ""
    tag_name = tag.GetValue() or ""
    if "::" in tag_name:
        tag_name = tag_name.split("::")[-1]
    type_name = obj.GetType().GetUnqualifiedType().GetName()
    payload = obj.GetChildMemberWithName("$payload")
    if payload.IsValid():
        member = payload.GetChildMemberWithName(tag_name)
        if member.IsValid():
            val_str = member.GetSummary() or member.GetValue() or ""
            return f"{type_name}.{tag_name}({val_str})"
    return f"{type_name}.{tag_name}"


class ValkArraySyntheticProvider:
    def __init__(self, valobj, _dict):
        self.valobj = valobj
        self.length = 0
        self.base = 0
        self.elem_type = None
        self.elem_size = 0

    def update(self):
        obj = _deref_if_ptr(self.valobj)
        if obj is None:
            self.length = 0
            return False
        self.length, self.base, self.elem_type, self.elem_size = _array_storage(obj)
        return False

    def num_children(self):
        return min(self.length, MAX_ELEMENTS)

    def get_child_index(self, name):
        try:
            return int(name.lstrip("[").rstrip("]"))
        except ValueError:
            return -1

    def get_child_at_index(self, index):
        if index < 0 or index >= self.num_children() or self.elem_type is None:
            return None
        addr = self.base + index * self.elem_size
        return self.valobj.CreateValueFromAddress(f"[{index}]", addr, self.elem_type)

    def has_children(self):
        return self.num_children() > 0


class ValkSliceSyntheticProvider:
    def __init__(self, valobj, _dict):
        self.valobj = valobj
        self.length = 0
        self.base = 0
        self.elem_type = None
        self.elem_size = 0
        self.is_bytes = False

    def update(self):
        obj = _deref_if_ptr(self.valobj)
        if obj is None:
            self.length = 0
            return False
        self.length = obj.GetChildMemberWithName("length").GetValueAsUnsigned(0)
        data = obj.GetChildMemberWithName("data")
        self.base = data.GetValueAsUnsigned(0)
        self.elem_type = data.GetType().GetPointeeType()
        self.elem_size = self.elem_type.GetByteSize()
        self.is_bytes = self.elem_size == 1 and self.elem_type.GetName() in ("char", "u8")
        return False

    def num_children(self):
        if self.is_bytes or self.base == 0 or self.elem_size == 0:
            return 0
        return min(self.length, MAX_ELEMENTS)

    def get_child_index(self, name):
        try:
            return int(name.lstrip("[").rstrip("]"))
        except ValueError:
            return -1

    def get_child_at_index(self, index):
        if index < 0 or index >= self.num_children():
            return None
        addr = self.base + index * self.elem_size
        return self.valobj.CreateValueFromAddress(f"[{index}]", addr, self.elem_type)

    def has_children(self):
        return self.num_children() > 0


class ValkMapSyntheticProvider:
    def __init__(self, valobj, _dict):
        self.valobj = valobj
        self.items = []

    def update(self):
        self.items = []
        obj = _deref_if_ptr(self.valobj)
        if obj is None:
            return False
        entries = _deref_if_ptr(obj.GetChildMemberWithName("entries"))
        if entries is None:
            return False
        length, base, entry_type, entry_size = _array_storage(entries)
        if length == 0 or entry_type is None:
            return False
        hole_set = set()
        holes = obj.GetChildMemberWithName("holes").GetValueAsUnsigned(0)
        if holes > 0:
            hm = _deref_if_ptr(obj.GetChildMemberWithName("hole_marks"))
            if hm is not None:
                hm_len, hm_base, hm_type, hm_size = _array_storage(hm)
                for i in range(min(hm_len, length)):
                    mark = obj.CreateValueFromAddress("", hm_base + i * hm_size, hm_type)
                    if mark.GetValueAsUnsigned(0) != 0:
                        hole_set.add(i)
        for i in range(length):
            if i in hole_set:
                continue
            self.items.append((base + i * entry_size, entry_type))
            if len(self.items) >= MAX_ELEMENTS:
                break
        return False

    def num_children(self):
        return len(self.items)

    def get_child_index(self, name):
        try:
            return int(name.lstrip("[").rstrip("]"))
        except ValueError:
            return -1

    def get_child_at_index(self, index):
        if index < 0 or index >= len(self.items):
            return None
        addr, entry_type = self.items[index]
        return self.valobj.CreateValueFromAddress(f"[{index}]", addr, entry_type)

    def has_children(self):
        return len(self.items) > 0


def _is_named_union(sbtype, _dict):
    t = sbtype.GetPointeeType() if sbtype.IsPointerType() else sbtype
    for i in range(t.GetNumberOfFields()):
        f = t.GetFieldAtIndex(i)
        if f.GetName() == "$tag":
            return f.GetType().GetTypeClass() == lldb.eTypeClassEnumeration
    return False


def __lldb_init_module(debugger, _internal_dict):
    cat = debugger.CreateCategory("valk")
    cat.SetEnabled(True)

    # String
    debugger.HandleCommand(
        'type summary add -w valk -F valk_lldb.valk_string_summary -x "^String$"'
    )
    # ByteBuffer (value and pointer)
    debugger.HandleCommand(
        'type summary add -w valk -F valk_lldb.valk_bytebuffer_summary -x "^ByteBuffer( \\*)?$"'
    )
    # Slices: &[T], mut &[T], local &[T], etc.
    debugger.HandleCommand(
        'type summary add -w valk -F valk_lldb.valk_slice_summary -x "&\\[.+\\]$"'
    )
    debugger.HandleCommand(
        'type synthetic add -w valk -l valk_lldb.ValkSliceSyntheticProvider -x "&\\[.+\\]$"'
    )
    # Array[T] (value and pointer)
    debugger.HandleCommand(
        'type summary add -w valk -F valk_lldb.valk_array_summary -x "^Array\\[.+\\]( \\*)?$"'
    )
    debugger.HandleCommand(
        'type synthetic add -w valk -l valk_lldb.ValkArraySyntheticProvider -x "^Array\\[.+\\]( \\*)?$"'
    )
    # Map[V] and HashMap[K, V] (value and pointer)
    debugger.HandleCommand(
        'type summary add -w valk -F valk_lldb.valk_map_summary -x "^(Hash)?Map\\[.+\\]( \\*)?$"'
    )
    debugger.HandleCommand(
        'type synthetic add -w valk -l valk_lldb.ValkMapSyntheticProvider -x "^(Hash)?Map\\[.+\\]( \\*)?$"'
    )
    # Named tagged unions (any struct with an enum `$tag` field)
    debugger.HandleCommand(
        'type summary add -w valk -F valk_lldb.valk_union_summary --recognizer-function valk_lldb._is_named_union'
    )
