import os
import subprocess

# Default Addresses (Vivado usually assigns these)
NPU_CTRL_ADDR = "0x80000000"
FIFO_BASE_ADDR = "0x44A00000"

# FIFO Register Offsets
TDFV = f"0x{int(FIFO_BASE_ADDR, 16) + 0x0C:08X}" # Transmit Vacancy
TDFD = f"0x{int(FIFO_BASE_ADDR, 16) + 0x10:08X}" # Transmit Data
TLR  = f"0x{int(FIFO_BASE_ADDR, 16) + 0x14:08X}" # Transmit Length
RDFO = f"0x{int(FIFO_BASE_ADDR, 16) + 0x1C:08X}" # Receive Occupancy
RDFD = f"0x{int(FIFO_BASE_ADDR, 16) + 0x20:08X}" # Receive Data
RLR  = f"0x{int(FIFO_BASE_ADDR, 16) + 0x24:08X}" # Receive Length

print("Reading hex files...")
with open('weights.hex', 'r') as f:
    weights = [line.strip() for line in f.readlines() if line.strip()]
    
with open('image.hex', 'r') as f:
    image = [line.strip() for line in f.readlines() if line.strip()]

print(f"Loaded {len(weights)} weights and {len(image)} image pixels.")

# Generate TCL script to execute via JTAG
tcl_code = f"""
open_hw_manager
connect_hw_server -allow_non_jtag
open_hw_target
current_hw_device [lindex [get_hw_devices] 0]
refresh_hw_device -update_hw_probes false [lindex [get_hw_devices] 0]

set jtag_axi [get_hw_axis hw_axi_1]

# Function to write a single word
proc write_reg {{addr data}} {{
    global jtag_axi
    create_hw_axi_txn wr_txn $jtag_axi -type WRITE -address $addr -data $data -force
    run_hw_axi wr_txn
}}

# Function to read a single word
proc read_reg {{addr}} {{
    global jtag_axi
    create_hw_axi_txn rd_txn $jtag_axi -type READ -address $addr -force
    run_hw_axi rd_txn
    return [get_property DATA [get_hw_axi_txns rd_txn]]
}}

puts "Setting NPU to Load Mode (load=1)..."
write_reg {NPU_CTRL_ADDR} 00000001

puts "Loading {len(weights)} weights into FIFO..."
set weights [list {" ".join([w.zfill(8) for w in weights])}]
foreach w $weights {{
    write_reg {TDFD} $w
}}
# Write to TLR (Transmit Length Register) to initiate the AXI-Stream transfer. Length is in bytes.
write_reg {TLR} [format "%08X" [expr {{{len(weights)} * 4}}]]

puts "Setting NPU to Compute Mode (load=0)..."
write_reg {NPU_CTRL_ADDR} 00000000

puts "Feeding {len(image)} image pixels into FIFO..."
set pixels [list {" ".join([p.zfill(8) for p in image])}]
foreach p $pixels {{
    write_reg {TDFD} $p
}}
# Write to TLR to initiate transfer
write_reg {TLR} [format "%08X" [expr {{{len(image)} * 4}}]]

puts "Waiting for NPU to compute..."
after 1000

puts "Reading 676 pixels from NPU output FIFO..."
# Check RLR (Receive Length Register)
set rx_len [read_reg {RLR}]
puts "FIFO says there are $rx_len bytes waiting."

set fp [open "fpga_hardware_output.hex" w]
for {{set i 0}} {{$i < 676}} {{incr i}} {{
    set val [read_reg {RDFD}]
    puts $fp $val
}}
close $fp
puts "Hardware Inference Complete! Output saved to fpga_hardware_output.hex."

exit
"""

with open('jtag_test.tcl', 'w') as f:
    f.write(tcl_code)

print("Generated jtag_test.tcl. Running Hardware In the Loop test over USB...")

# Execute the TCL script via Vivado in batch mode
subprocess.run(["vivado", "-mode", "batch", "-source", "jtag_test.tcl"], check=True)

print("Test complete! You can now run 3_visualize.py to see the FPGA output.")
