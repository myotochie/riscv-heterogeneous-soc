#!/usr/bin/env python3
"""Independent sequential subset interpreter for the CF-05 C-globals fixture.

Fail closed on unimplemented instructions and invalid memory. This deliberately
is not a general RISC-V compliance model; input RAM and ROM are byte/word HEX.
"""
import pathlib,sys
MASK=(1<<64)-1
BASE=0x80000000
def sext(v,b):
 v&=(1<<b)-1
 return v-(1<<b) if v>>(b-1) else v

def compare(rom_path,ram_path,trace_path,done):
 rom=[int(x,16) for x in pathlib.Path(rom_path).read_text().split()]
 ram=bytearray(int(x,16) for x in pathlib.Path(ram_path).read_text().split())
 assert len(ram)==4096
 registers=[0]*32;pc=BASE
 rows=pathlib.Path(trace_path).read_text().splitlines()
 if not rows:raise ValueError('empty trace')
 for index,row in enumerate(rows):
  observed=[int(x,16) for x in row.split()]
  if len(observed)!=9:raise ValueError('malformed trace')
  if pc<BASE or (pc-BASE)%4 or (pc-BASE)//4>=len(rom):raise ValueError('invalid PC')
  insn=rom[(pc-BASE)//4];op=insn&127;rd=(insn>>7)&31;f=(insn>>12)&7;rs1=(insn>>15)&31;rs2=(insn>>20)&31;f7=insn>>25
  a=registers[rs1];b=registers[rs2];next_pc=(pc+4)&MASK;write=None;kind=size=address=value=0
  if op==0x37:write=sext(insn&0xfffff000,32)
  elif op==0x17:write=pc+sext(insn&0xfffff000,32)
  elif op==0x13 and f==0:write=a+sext(insn>>20,12)
  elif op==0x1b and f==0:write=sext(a+sext(insn>>20,12),32)
  elif op==0x3b and f==0 and f7==0:write=sext(a+b,32)
  elif op in (3,35):
   imm=sext(insn>>20,12) if op==3 else sext(((insn>>25)<<5)|((insn>>7)&31),12)
   address=(a+imm)&MASK;size=1<<(f&3)
   if address%size or address+size>len(ram):raise ValueError('memory fault')
   if op==3:
    if f>6:raise ValueError('illegal load')
    value=int.from_bytes(ram[address:address+size],'little')
    if f<4:value=sext(value,size*8)&MASK
    write=value;kind=1
   else:
    if f>3:raise ValueError('illegal store')
    value=b&((1<<(size*8))-1);ram[address:address+size]=value.to_bytes(size,'little');kind=2
  elif op==0x63:
   imm=sext(((insn>>31)<<12)|(((insn>>7)&1)<<11)|(((insn>>25)&63)<<5)|(((insn>>8)&15)<<1),13)
   if f==0:take=a==b
   elif f==1:take=a!=b
   elif f==7:take=a>=b
   else:raise ValueError('unsupported branch')
   if take:next_pc=(pc+imm)&MASK
  elif op==0x6f:
   imm=sext(((insn>>31)<<20)|(((insn>>12)&255)<<12)|(((insn>>20)&1)<<11)|(((insn>>21)&1023)<<1),21)
   write=pc+4;next_pc=(pc+imm)&MASK
  elif op==0x67 and f==0:
   write=pc+4;next_pc=((a+sext(insn>>20,12))&MASK)&~1
  else:raise ValueError(f'unsupported instruction {insn:08x} at {pc:x}')
  we=int(write is not None and rd!=0);result=(write&MASK) if we else 0
  expected=[pc,insn,we,rd if we else 0,result,kind,size,address,value]
  if observed!=expected:raise AssertionError(f'retirement {index}: RTL={observed!r}, reference={expected!r}')
  if pc==done and index!=len(rows)-1:raise AssertionError('trace continues after done')
  if we:registers[rd]=result
  pc=next_pc
 if observed[0]!=done:raise AssertionError('trace ended before done')
 print(f'PASS reference comparison: {len(rows)} retirements, PC/instruction/GPR/memory')
if __name__=='__main__':
 if len(sys.argv)!=5:raise SystemExit('usage: compare_retirement.py ROM.hex RAM.hex trace.txt DONE')
 compare(*sys.argv[1:4],int(sys.argv[4],0))
