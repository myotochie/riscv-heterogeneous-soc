#include "Vdata_memory.h"
#include "verilated.h"
#include <cstdint>
#include <iostream>
#include <stdexcept>
int main(int argc,char**argv){
 Verilated::commandArgs(argc,argv);Vdata_memory d;unsigned count=0;
 auto check=[&](bool ok,const char*msg){++count;if(!ok)throw std::runtime_error(msg);};
 auto tick=[&](){d.clk=0;d.eval();d.clk=1;d.eval();d.clk=0;d.eval();};
 d.clk=0;d.reset=0;d.mem_read=0;d.mem_write=1;d.access_funct3=3;d.address=0;d.write_data=0x807f80ff7f018000ULL;tick();
 const uint8_t bytes[]={0,0x80,1,0x7f,0xff,0x80,0x7f,0x80};
 d.mem_write=0;d.mem_read=1;
 for(unsigned i=0;i<8;++i){d.address=i;d.access_funct3=0;d.eval();uint64_t sign=bytes[i]&0x80 ? 0xffffffffffffff00ULL : 0;check(!d.access_fault&&d.read_data==(sign|bytes[i]),"LB");d.access_funct3=4;d.eval();check(d.read_data==bytes[i],"LBU");}
 for(unsigned i=0;i<8;i+=2){uint16_t v=uint16_t(bytes[i])|(uint16_t(bytes[i+1])<<8);d.address=i;d.access_funct3=1;d.eval();uint64_t sign=v&0x8000 ? 0xffffffffffff0000ULL : 0;check(!d.access_fault&&d.read_data==(sign|v),"LH");d.access_funct3=5;d.eval();check(d.read_data==v,"LHU");}
 d.address=4;d.access_funct3=6;d.eval();check(d.read_data==0x807f80ffULL,"LWU");d.access_funct3=2;d.eval();check(d.read_data==0xffffffff807f80ffULL,"LW sign");
 d.mem_read=0;d.mem_write=1;d.access_funct3=0;d.address=1;d.write_data=0x44;tick();d.access_funct3=1;d.address=4;d.write_data=0x1234;tick();
 d.mem_write=0;d.mem_read=1;d.access_funct3=3;d.address=0;d.eval();check(d.read_data==0x807f12347f014400ULL,"SB and SH preserve adjacent bytes");
 for(unsigned f=0;f<4;++f){unsigned size=1u<<f;d.access_funct3=f;d.address=4096-size;d.eval();check(!d.access_fault,"last aligned address valid");d.address=4096;d.eval();check(d.access_fault&&d.out_of_range_fault&&!d.misaligned_fault,"aligned out of range");if(size>1){d.address=4095;d.eval();check(d.access_fault&&d.misaligned_fault&&!d.out_of_range_fault,"misaligned has priority");}}
 d.mem_read=0;d.mem_write=1;d.access_funct3=1;d.address=1;d.write_data=0;tick();d.mem_write=0;d.mem_read=1;d.access_funct3=3;d.address=0;d.eval();check(d.read_data==0x807f12347f014400ULL,"faulting SH has no effect");
 std::cout<<"PASS narrow memory: "<<count<<" checks\n";
}
