# Check that this Vivado installation and licence can target an FPGA part,
# from synthesis to bitstream generation.
#
# Usage, from a writable directory:
#   vivado -mode batch -source <path>/check_part.tcl -tclargs <part>
#
# Parts used by the project:
#   xc7a200tsbg484-1     Nexys Video (single-core work)
#   xc7vx485tffg1761-2   VC707 (multicore target)
#
# Exit code: 0 if every step passes, 1 otherwise.
#
# WARNING: the design has no pin constraints. Never load the generated
# bitstream on a board: Vivado chooses the pins and voltages itself.

if {$argc != 1} {
    puts "TOOLCHECK usage: -tclargs <part>"
    exit 1
}

set part       [lindex $argv 0]
set script_dir [file dirname [file normalize [info script]]]

puts "TOOLCHECK vivado [version -short]"

# A missing part means the device family is not installed, or that the
# edition in use does not include it.
if {[llength [get_parts -quiet $part]] == 0} {
    puts "TOOLCHECK part $part FAIL: not available in this installation"
    exit 1
}
puts "TOOLCHECK part $part OK"

# Run one step; stop at the first failure so that the cause stays visible.
proc run_step {name command} {
    if {[catch {uplevel #0 $command} message]} {
        puts "TOOLCHECK $name FAIL: $message"
        exit 1
    }
    puts "TOOLCHECK $name OK"
}

run_step project   {create_project -in_memory -part $part}
run_step read      {read_verilog [file join $script_dir toolcheck_counter.v]}
run_step synth     {synth_design -top toolcheck_counter -part $part}
run_step opt       {opt_design}
run_step place     {place_design}
run_step route     {route_design}

# Without pin constraints these two checks would block the bitstream, which is
# generated here only to exercise the tool and its licence.
run_step drc       {set_property SEVERITY {Warning} [get_drc_checks {NSTD-1 UCIO-1}]}
run_step bitstream {write_bitstream -force toolcheck.bit}

puts "TOOLCHECK result PASS $part"
exit 0
