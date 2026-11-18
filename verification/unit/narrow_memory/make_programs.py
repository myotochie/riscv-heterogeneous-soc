import os,pathlib,subprocess,sys
root=pathlib.Path(sys.argv[1]);root.mkdir(parents=True,exist_ok=True)
def fixture(name,code,writes,trap=None,hazards=0):
 source=root/(name+'.S');obj=root/(name+'.o');elf=root/(name+'.elf');binary=root/(name+'.bin')
 source.write_text('.option norvc\n.option norelax\n.text\n'+code+'\n')
 subprocess.run([os.environ['RISCV_AS'],'-march=rv64i','-mabi=lp64','-o',str(obj),str(source)],check=True)
 subprocess.run([os.environ['RISCV_LD'],'--no-relax','-Ttext=0x80000000','-e','0x80000000','-o',str(elf),str(obj)],check=True)
 subprocess.run([os.environ['RISCV_OBJCOPY'],'-O','binary','--only-section=.text',str(elf),str(binary)],check=True)
 b=binary.read_bytes();assert len(b)%4==0
 (root/(name+'.hex')).write_text(''.join(f'{int.from_bytes(b[i:i+4],"little"):08x}\n' for i in range(0,len(b),4)))
 cause,epc,tval=trap or (0,0,0)
 (root/(name+'.expected')).write_text(f'{int(trap is not None):x} {cause:x} {epc:x} {tval:x} {hazards:x}\n'+''.join(f'{r:x} {v&((1<<64)-1):x}\n' for r,v in writes))
fixture('data','''
 addi x1,x0,-1
 sd x1,0(x0)
 sb x0,1(x0)
 sh x0,2(x0)
 lw x2,0(x0)
 lbu x3,0(x0)
 lb x4,0(x0)
 lhu x5,0(x0)
 lh x6,0(x0)
 sh x1,2(x0)
 lw x7,0(x0)
 lwu x8,0(x0)
 lh x9,2(x0)
 lhu x10,2(x0)
 sb x1,1(x0)
 lw x11,0(x0)
 lb x12,7(x0)
 lbu x13,1(x0)
 addi x14,x13,1
 done: jal x0,done
''',[(1,-1),(2,255),(3,255),(4,-1),(5,255),(6,255),(7,-65281),(8,0xffff00ff),(9,-1),(10,65535),(11,-1),(12,-1),(13,255),(14,256)],hazards=1)
for name,insn,cause,addr in [('lh_misaligned','lh x2,1(x0)',4,1),('sh_misaligned','sh x1,1(x0)',6,1),('lwu_misaligned','lwu x2,2(x0)',4,2),('lb_range','lb x2,0(x3)',5,4096),('lh_range','lhu x2,0(x3)',5,4096),('lwu_range','lwu x2,0(x3)',5,4096),('sb_range','sb x1,0(x3)',7,4096),('sh_range','sh x1,0(x3)',7,4096)]:
 code='addi x1,x0,-1\naddi x3,x0,2047\naddi x3,x3,2047\naddi x3,x3,2\n'+insn+'\naddi x4,x0,99\n.org 0x100\ndone: jal x0,done'
 fixture(name,code,[(1,-1),(3,2047),(3,4094),(3,4096)],(cause,0x80000010,addr))
