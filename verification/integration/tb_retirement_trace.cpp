#include "Vrv64_pipeline.h"
#include "Vrv64_pipeline___024root.h"
#include "verilated.h"
#include <cstdint>
#include <cstdlib>
#include <deque>
#include <fstream>
#include <iostream>
#include <stdexcept>
struct Memory { uint64_t pc,addr,value; unsigned kind,size; };
int main(int argc,char**argv){
 Verilated::commandArgs(argc,argv);if(argc!=3)return 2;uint64_t done=std::strtoull(argv[1],nullptr,0);std::ofstream out(argv[2]);if(!out)return 2;
 Vrv64_pipeline d;auto*r=d.rootp;std::deque<Memory> accesses;auto tick=[&](){d.clk=1;d.eval();d.clk=0;d.eval();};
 // Explicit verification fixture state; the RTL itself does not reset GPRs.
 for(unsigned i=0;i<31;++i)r->rv64_pipeline__DOT__u_frontend__DOT__u_fetch_decode__DOT__u_decode__DOT__u_regfile__DOT__regs[i]=0;
 d.clk=0;d.reset=1;d.stall=0;d.flush=0;d.eval();tick();tick();d.reset=0;bool finished=false;unsigned count=0;
 for(unsigned cycle=0;cycle<600;++cycle){d.eval();if(d.trap_valid_o)throw std::runtime_error("trace fixture trapped");
  if(d.mem_wb_valid){
   if(r->rv64_pipeline__DOT__mem_wb_illegal_instr||r->rv64_pipeline__DOT__mem_wb_mem_fault)throw std::runtime_error("unsupported retirement");
   uint32_t instr=d.mem_wb_instr;unsigned op=instr&127;Memory m{0,0,0,0,0};
   if(op==3||op==35){if(accesses.empty()||accesses.front().pc!=d.mem_wb_pc)throw std::runtime_error("memory association");m=accesses.front();accesses.pop_front();}
   out<<std::hex<<d.mem_wb_pc<<' '<<instr<<' '<<unsigned(d.wb_we)<<' '<<(d.wb_we?unsigned(d.wb_rd):0)<<' '<<(d.wb_we?uint64_t(d.wb_data):0)<<' '<<m.kind<<' '<<m.size<<' '<<m.addr<<' '<<m.value<<'\n';
   ++count;if(d.mem_wb_pc==done){finished=true;break;}
  }
  if(r->rv64_pipeline__DOT__ex_mem_valid && (r->rv64_pipeline__DOT__ex_mem_mem_read||r->rv64_pipeline__DOT__ex_mem_mem_write)){
   if(r->rv64_pipeline__DOT__mem_access_fault)throw std::runtime_error("memory fault");
   unsigned size=1u<<((r->rv64_pipeline__DOT__ex_mem_instr>>12)&3),wr=r->rv64_pipeline__DOT__ex_mem_mem_write;
   uint64_t value=wr?r->rv64_pipeline__DOT__ex_mem_rs2_value:r->rv64_pipeline__DOT__mem_read_data;
   if(wr&&size<8)value&=(1ULL<<(size*8))-1;
   accesses.push_back({r->rv64_pipeline__DOT__ex_mem_pc,r->rv64_pipeline__DOT__ex_mem_alu_result,value,wr?2u:1u,size});
  }
  tick();
 }
 if(!finished)throw std::runtime_error("trace timed out");
 std::cout<<"PASS captured "<<count<<" retirements\n";
}
