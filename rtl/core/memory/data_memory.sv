module data_memory #(
    parameter int unsigned MEM_SIZE_BYTES = 4096,
    parameter string INIT_FILE = ""
) (
    input  logic        clk,
    input  logic        reset,

    input  logic        mem_read,
    input  logic        mem_write,
    input  logic [2:0]  access_funct3,

    input  logic [63:0] address,
    input  logic [63:0] write_data,

    output logic [63:0] read_data,
    output logic        access_fault,
    output logic        misaligned_fault,
    output logic        out_of_range_fault
);

    // Byte-addressable memory.
    logic [7:0] mem [0:MEM_SIZE_BYTES-1];

    // Optional initialization for RTL simulation.
    initial begin
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, mem);
        end
    end

    localparam int unsigned ADDR_BITS = $clog2(MEM_SIZE_BYTES);

    logic address_valid;
    logic address_aligned;
    logic address_in_range;
    logic [ADDR_BITS-1:0] byte_index;
    logic [3:0] access_bytes;

    // Natural alignment and range are checked for the actual access size.
    always_comb begin
        case (access_funct3[1:0])
            2'b00: begin access_bytes = 4'd1; address_aligned = 1'b1; end
            2'b01: begin access_bytes = 4'd2; address_aligned = !address[0]; end
            2'b10: begin access_bytes = 4'd4; address_aligned = address[1:0] == 0; end
            default: begin access_bytes = 4'd8; address_aligned = address[2:0] == 0; end
        endcase
        address_in_range = (64'(MEM_SIZE_BYTES) >= 64'(access_bytes)) &&
                           (address <= 64'(MEM_SIZE_BYTES) - 64'(access_bytes));

        address_valid = address_aligned && address_in_range;

        byte_index = address[ADDR_BITS-1:0];
    end

    // Classify memory address faults.
    always_comb begin
        misaligned_fault   = 1'b0;
        out_of_range_fault = 1'b0;

        if (mem_read || mem_write) begin
            misaligned_fault   = !address_aligned;
            out_of_range_fault = address_aligned && !address_in_range;
        end
    end

    // Combinational 64-bit read, little-endian.
    always_comb begin
        read_data = 64'b0;
        access_fault = 1'b0;

        if (mem_read || mem_write) begin
            if (!address_valid) begin
                access_fault = 1'b1;
            end else if (mem_read) begin
                for (int i = 0; i < 8; i++) begin
                    if (i < int'(access_bytes))
                        read_data[i*8 +: 8] = mem[byte_index + ADDR_BITS'(i)];
                end
                if (!access_funct3[2]) begin
                    case (access_funct3[1:0])
                        2'b00: read_data[63:8] = {56{read_data[7]}};
                        2'b01: read_data[63:16] = {48{read_data[15]}};
                        2'b10: read_data[63:32] = {32{read_data[31]}};
                        default: begin end
                    endcase
                end
            end
        end
    end

    // Synchronous 64-bit write.
    always_ff @(posedge clk) begin
        if (!reset && mem_write && address_valid) begin
            for (int i = 0; i < 8; i++) begin
                if (i < int'(access_bytes))
                    mem[byte_index + ADDR_BITS'(i)] <= write_data[i*8 +: 8];
            end
        end
    end

endmodule
