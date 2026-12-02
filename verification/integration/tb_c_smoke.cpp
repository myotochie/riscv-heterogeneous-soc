#include "Vrv64_pipeline.h"
#include "verilated.h"
#include <iostream>
#include <stdexcept>
int main(int argc,char**argv){
 Verilated::commandArgs(argc,argv);Vrv64_pipeline d;
 auto tick=[&](){d.clk=0;d.eval();d.clk=1;d.eval();d.clk=0;d.eval();};
 d.reset=1;d.stall=0;d.flush=0;tick();tick();d.reset=0;
 bool stack=false,result=false,signature=false;
 for(unsigned i=0;i<400;++i){d.clk=0;d.eval();
  if(d.trap_valid_o)throw std::runtime_error("unexpected trap");
  if(d.wb_we&&d.wb_rd==2&&d.wb_data==4096)stack=true;
  if(d.wb_we&&d.wb_rd==10&&d.wb_data==42)result=true;
  if(d.wb_we&&d.wb_rd==11&&d.wb_data==42)signature=true;
  tick();
 }
 if(!stack||!result||!signature)throw std::runtime_error("stack, C return or RAM signature missing");
 std::cout<<"PASS C smoke: initialized stack, C return and stored/reloaded signature 42\n";
}
