#!/usr/bin/env python3
"""Validate this bounded Harvard ELF contract and emit ROM words and RAM bytes."""
import argparse
import struct
from pathlib import Path
from elf_to_hex import ImageError, instruction_supported, require, unpack

def convert(data):
    require(len(data)>=64 and data[:7]==b'\x7fELF\x02\x01\x01', 'require ELF64 little-endian')
    (_, typ, machine, version, entry, phoff, shoff, flags, ehsize, phentsize,
     phnum, shentsize, shnum, shstrndx)=unpack(data,0,'<16sHHIQQQIHHHHHH')
    require((typ,machine,version,entry,flags,ehsize,phentsize)==(2,243,1,0x80000000,0,64,56),'invalid ELF header')
    require(0<phnum<65535 and phoff>=64 and phoff+phnum*56<=len(data),'invalid program headers')
    require(shentsize==64 and shnum>0 and 0<shstrndx<shnum and shoff>=64 and shoff+shnum*64<=len(data),'invalid section headers')
    segments=[]
    for i in range(phnum):
        kind,perms,off,va,pa,filesz,memsz,align=unpack(data,phoff+i*56,'<IIQQQQQQ')
        require(kind not in (2,3,7),'dynamic/interpreter/TLS unsupported')
        if kind!=1: continue
        require(perms in (5,6) and va==pa and 0<memsz and filesz<=memsz,'invalid segment')
        require(off<=len(data) and filesz<=len(data)-off,'truncated segment')
        require(align in (0,1) or (align & (align-1)==0 and va%align==off%align),'invalid segment alignment')
        lo,hi=(0x80000000,0x80001000) if perms==5 else (0x100,0xc00)
        require(lo<=va and va+memsz<=hi,'segment outside assigned memory')
        if perms==5: require(va%4==0 and filesz==memsz and filesz%4==0,'invalid text segment')
        require(all(va+memsz<=s[0] or s[0]+s[3]<=va for s in segments),'overlapping segments')
        segments.append((va,off,filesz,memsz,perms))
    text=[s for s in segments if s[4]==5]; ram=[s for s in segments if s[4]==6]
    require(len(text)==1 and len(ram)==1 and text[0][0]==entry,'require one text and one RAM segment')
    sections=[unpack(data,shoff+i*64,'<IIQQQQIIQQ') for i in range(shnum)]
    strings=sections[shstrndx];require(strings[1]==3 and strings[4]+strings[5]<=len(data),'invalid section names')
    names=data[strings[4]:strings[4]+strings[5]]
    allocated=[]
    for nameoff,kind,attrs,addr,off,size,link,info,align,entsize in sections:
        require(nameoff<len(names) and b'\0' in names[nameoff:],'invalid section name')
        if not attrs&2 or not size:continue
        name=names[nameoff:names.index(b'\0',nameoff)].decode('ascii')
        require(name in ('.text','.rodata','.data','.bss'),'unsupported allocated section')
        expected=5 if name=='.text' else 6
        require(not attrs&0x400 and (kind==8 if name=='.bss' else kind==1),'invalid section type')
        require((bool(attrs&4) and not attrs&1) if name=='.text' else
                (not attrs&4 and bool(attrs&1)==(name in ('.data','.bss'))),'invalid section flags')
        require(name not in [item[0] for item in allocated] and
                all(addr+size<=a or a+n<=addr for _,a,n in allocated),'overlapping or duplicate allocated sections')
        allocated.append((name,addr,size))
        require(any(p==expected and va<=addr and addr+size<=va+memsz and
                    ((kind==8 and addr>=va+fs) or (kind!=8 and off==so+addr-va and addr+size<=va+fs))
                    for va,so,fs,memsz,p in segments),'section outside mapped segment')
    require({name for name,_,_ in allocated}=={'.text','.rodata','.data','.bss'},'required sections missing')
    va,off,fs,_,_=text[0]; payload=data[off:off+fs]
    words=[]
    for pos in range(0,len(payload),4):
        word=int.from_bytes(payload[pos:pos+4],'little')
        require(instruction_supported(word),f'unsupported instruction 0x{word:08x} at 0x{va+pos:x}')
        words.append(f'{word:08x}')
    # Poison all uninitialized RAM; only initialized bytes come from the ELF.
    image=bytearray([0xa5]*4096)
    va,off,fs,_,_=ram[0];image[va:va+fs]=data[off:off+fs]
    return '\n'.join(words)+'\n',''.join(f'{v:02x}\n' for v in image)

def main():
    p=argparse.ArgumentParser();p.add_argument('elf',type=Path);p.add_argument('rom',type=Path);p.add_argument('ram',type=Path);a=p.parse_args()
    try:
        require(len({a.elf.resolve(),a.rom.resolve(),a.ram.resolve()})==3,'paths must be distinct')
        text,ram=convert(a.elf.read_bytes());a.rom.write_text(text);a.ram.write_text(ram)
    except (OSError,ValueError,UnicodeError,struct.error,ImageError) as e:p.exit(1,f'SPLIT_IMAGE_ERROR: {e}\n')
if __name__=='__main__':main()
