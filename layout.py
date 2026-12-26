#!/usr/bin/env python3
"""Regenerate bindgen layout assertions from the same C header for ARM32."""
import os, sys, pathlib, re, subprocess
args=sys.argv[1:]
if "godot_ffi" in args and "armv7-linux-androideabi" in args and "OUT_DIR" in os.environ:
    f=pathlib.Path(os.environ["OUT_DIR"])/"gdextension_interface.rs"
    s=f.read_text()
    pattern=r'((?:(size_of|align_of)::<(GDExtension\w+)>\(\)|offset_of!\(\s*(GDExtension\w+),\s*(\w+)\s*\))\s*-\s*)\d+usize'
    expr=[]
    for _,op,ty,record,field in re.findall(pattern,s):
        if op:
            expr.append(('sizeof' if op=='size_of' else '_Alignof')+'('+ty+')')
        else:
            expr.append('__builtin_offsetof('+record+','+('type' if field=='type_' else field)+')')
    assert len(expr)>100
    c=f.with_suffix('.h').read_text()
    # Freestanding target builtins also work with a minimal NDK installation.
    c=c.replace('#include <stddef.h>','typedef __SIZE_TYPE__ size_t; typedef __WCHAR_TYPE__ wchar_t;')
    c=c.replace('#include <stdint.h>','\n'.join(f'typedef __{prefix.upper()}INT{n}_TYPE__ {prefix}int{n}_t;' for n in (8,16,32,64) for prefix in ('','u')))
    c+='\nunsigned layout[] = {'+','.join(expr)+'};'
    ir=subprocess.check_output([os.environ['CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_LINKER'],'-x','c','-S','-emit-llvm','-o','-','-'],input=c,text=True)
    layout=next(row for row in ir.splitlines() if row.startswith('@layout ='))
    vals=re.findall(r'i32 (\d+)',layout)
    assert len(vals)==len(expr)
    seq=iter(vals)
    fixed=re.sub(pattern,lambda m:m[1]+next(seq)+'usize',s)
    if fixed!=s:f.write_text(fixed)
os.execvp(args[0],args)
