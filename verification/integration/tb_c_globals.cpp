#include "Vrv64_pipeline.h"
#include "verilated.h"
#include <cstdlib>
#include <iostream>
#include <stdexcept>
int main(int argc,char**argv){
 Verilated::commandArgs(argc,argv);if(argc!=2)return 2;uint64_t expected=std::strtoull(argv[1],nullptr,0);Vrv64_pipeline d;
 auto tick=[&](){d.clk=0;d.eval();d.clk=1;d.eval();d.clk=0;d.eval();};
 d.reset=1;d.stall=0;d.flush=0;tick();tick();d.reset=0;
 bool stack=false,result=false,signature=false;
 for(unsigned i=0;i<400;++i){d.clk=0;d.eval();if(d.trap_valid_o)throw std::runtime_error("unexpected trap");
  if(d.wb_we&&d.wb_rd==2&&d.wb_data==4096)stack=true;
  if(d.wb_we&&d.wb_rd==10&&d.wb_data==expected)result=true;
  if(d.wb_we&&d.wb_rd==11&&d.wb_data==expected)signature=true;
  tick();
 }
 if(!stack||!result||!signature)throw std::runtime_error("stack, return or signature missing");
 std::cout<<"PASS C globals signature="<<expected<<"\n";
}
