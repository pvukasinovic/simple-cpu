module DReg #(parameter WIDTH = 8) (
    input clk, 
    input reset, 
    input [WIDTH-1:0] D, 
    output logic [WIDTH-1:0] Q
);

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            Q <= {WIDTH{1'b0}};
        end else begin
            Q <= D;
        end
    end

endmodule

module Mux4to1 #(parameter WIDTH = 8) (
    input [WIDTH-1:0] A, 
    input [WIDTH-1:0] B, 
    input [WIDTH-1:0] C, 
    input [WIDTH-1:0] D, 
    input [1:0] sel, 
    output logic [WIDTH-1:0] Y
);

    always @(*) begin
        case (sel)
            2'b00: Y = A;
            2'b01: Y = B;
            2'b10: Y = C;
            2'b11: Y = D;
            default: Y = {WIDTH{1'b0}};
        endcase
    end
endmodule

module Mux16to1 (
    input [7:0] i0, 
    input [7:0] i1, 
    input [7:0] i2, 
    input [7:0] i3, 
    input [7:0] i4, 
    input [7:0] i5, 
    input [7:0] i6, 
    input [7:0] i7, 
    input [7:0] i8, 
    input [7:0] i9, 
    input [7:0] i10, 
    input [7:0] i11, 
    input [7:0] i12, 
    input [7:0] i13, 
    input [7:0] i14, 
    input [7:0] i15, 
    input [3:0] sel, 
    output logic [7:0] Y
);

logic [7:0] Y0, Y1, Y2, Y3;

Mux4to1 #(.WIDTH(8)) mux0 (
    .A(i0), 
    .B(i1), 
    .C(i2), 
    .D(i3), 
    .sel(sel[1:0]), 
    .Y(Y0)
);

Mux4to1 #(.WIDTH(8)) mux1 (
    .A(i4), 
    .B(i5), 
    .C(i6), 
    .D(i7), 
    .sel(sel[1:0]), 
    .Y(Y1)
);

Mux4to1 #(.WIDTH(8)) mux2 (
    .A(i8), 
    .B(i9), 
    .C(i10), 
    .D(i11), 
    .sel(sel[1:0]), 
    .Y(Y2)
);

Mux4to1 #(.WIDTH(8)) mux3 (
    .A(i12), 
    .B(i13), 
    .C(i14), 
    .D(i15), 
    .sel(sel[1:0]), 
    .Y(Y3)
);

Mux4to1 #(.WIDTH(8)) muxAggregate (
    .A(Y0), 
    .B(Y1), 
    .C(Y2), 
    .D(Y3), 
    .sel(sel[3:2]), 
    .Y(Y)
);

endmodule

module RegFile (
    input clk, 
    input reset, 
    input [3:0] read_addr1, 
    input [3:0] read_addr2, 
    input [3:0] write_addr, 
    input [7:0] write_data, 
    input write_enable, 
    output logic [7:0] read_data1, 
    output logic [7:0] read_data2
);

logic [7:0] mem [15:0];

assign read_data1 = mem[read_addr1];
assign read_data2 = mem[read_addr2];

always @(posedge clk or posedge reset) begin
    if (reset) begin
        for (int i = 0; i < 16; i++) begin
            mem[i] <= 8'b0;
        end
    end else if (write_enable) begin
        mem[write_addr] <= write_data;
    end
end

endmodule

module ROM (
    input [7:0] addr, 
    output logic [15:0] data
);

always_comb begin
    case (addr)
        8'h00: data = 16'h1000;  // LDI
        8'h01: data = 16'h1011;  // LDI
        8'h02: data = 16'h1002;  // LDI
        8'h03: data = 16'h10A3;  // LDI
        8'h04: data = 16'hD236;  // CMPJ
        8'h05: data = 16'h2014;  // ADD
        8'h06: data = 16'h4100;  // ADI
        8'h07: data = 16'h4401;  // ADI
        8'h08: data = 16'h8022;  // INC
        8'h09: data = 16'hE040;  // JMP
        8'h0A: data = 16'h4405;  // ADI
        8'h0B: data = 16'h6536;  // DIV
        8'h0C: data = 16'h5637;  // MUL
        8'h0D: data = 16'h3538;  // SUB
        8'h0E: data = 16'h4329;  // ADI
        8'h0F: data = 16'h709A;  // DEC
        8'h10: data = 16'h70AB;  // DEC
        8'h11: data = 16'hBB8C;  // XOR
        8'h12: data = 16'h9C1D;  // NOR
        8'h13: data = 16'hC0DF;  // COMP
        8'h14: data = 16'hF000;  // HALT
        default: data = 16'hF000; 
    endcase
end

endmodule

module ALU (
    input [7:0] A, B,
    input [3:0] RA, RB, RD,
    input [3:0] OPCODE,
    output logic [7:0] alu_out,
    output logic Cout, OF,
    output logic jump_taken,
    output logic [7:0] jump_addr
);

    logic [7:0] r0, r1, r2, r3, r4, r5, r6, r7;
    logic [7:0] r8, r9, r10, r11, r12, r13, r14, r15;

    logic [8:0] add_full, adi_full, inc_full;

    assign add_full = {1'b0, A} + {1'b0, B};
    assign adi_full = {1'b0, A} + {5'b0, RB};
    assign inc_full = {1'b0, B} + 9'b1;

    assign r0 = 8'b0;                          // 0x0: undefined opcode
    assign r1 = {RA, RB};                      // 0x1: LDI  → contents of RD = {RA,RB}
    assign r2 = add_full[7:0];                 // 0x2: ADD  → A + B
    assign r3 = A - B;                         // 0x3: SUB  → A - B
    assign r4 = adi_full[7:0];                 // 0x4: ADI  → A + RB
    assign r5 = A * B;                         // 0x5: MUL  (low 8 bits)
    assign r6 = (B == 0) ? 8'b0 : A / B;       // 0x6: DIV  (guard div-by-zero)
    assign r7 = B - 8'd1;                      // 0x7: DEC  → B - 1
    assign r8 = inc_full[7:0];                 // 0x8: INC  → B + 1
    assign r9 = ~(A | B);                      // 0x9: NOR
    assign r10 = ~(A & B);                      // 0xA: NAND
    assign r11 = A ^ B;                         // 0xB: XOR
    assign r12 = ~B;                            // 0xC: COMP → ~B
    assign r13 = 8'b0;                          // 0xD: CMPJ — doesn't write RegFile
    assign r14 = 8'b0;                          // 0xE: JMP  — doesn't write RegFile
    assign r15 = 8'b0;                          // 0xF: HALT — doesn't write RegFile

    Mux16to1 alu_mux (
       .i0(r0),
       .i1(r1),   
       .i2(r2),   
       .i3(r3),
       .i4(r4),   
       .i5(r5),   
       .i6(r6),   
       .i7(r7),
       .i8(r8),   
       .i9(r9),   
       .i10(r10), 
       .i11(r11),
       .i12(r12), 
       .i13(r13), 
       .i14(r14), 
       .i15(r15),
       .sel(OPCODE),
       .Y(alu_out)
   );

    always_comb begin
        case (OPCODE)
           4'h2: Cout = add_full[8];
           4'h4: Cout = adi_full[8];
           4'h8: Cout = inc_full[8];
           default: Cout = 1'b0;
       endcase
    end

    always_comb begin
       case (OPCODE)
           4'h2, 
           4'h3, 
           4'h4, 
           4'h5, 
           4'h6, 
           4'h7, 
           4'h8:
               OF = (~A[7] ^ B[7]) & alu_out[7];
           default: OF = 1'b0;
       endcase
    end

    assign jump_taken = (OPCODE == 4'hD) && (A >= B);  // CMPJ taken when A >= B
    assign jump_addr  = {RA, RB};
endmodule

module lab5(
    input clk, reset, 
    output logic [3:0] OPCODE,
    output logic [1:0] State,
    output logic [7:0] PC, Alu_out, W_Reg, 
    output logic Cout, OF
);

logic [15:0] IR;
logic [3:0] RA, RB, RD;
logic [7:0] A, B;
logic [7:0] next_PC;
logic [1:0] next_state;
logic jump_taken;
logic [7:0] jump_addr;

localparam IF = 2'b00, EX = 2'b01, RWB = 2'b10;

ROM rom_inst (
    .addr(PC),
    .data(IR)
);

assign OPCODE = IR[15:12];
assign RA = IR[11:8];
assign RB = IR[7:4];
assign RD = IR[3:0];

logic reg_write_enable;
assign reg_write_enable = (State == RWB) &&
                          (OPCODE != 4'hD) &&
                          (OPCODE != 4'hE) &&
                          (OPCODE != 4'hF);

RegFile regfile (
    .clk(clk),
    .reset(reset),
    .read_addr1(RA),
    .read_addr2(RB),
    .write_addr(RD),
    .write_data(W_Reg),
    .write_enable(reg_write_enable),
    .read_data1(A),
    .read_data2(B)
);

ALU alu (
    .A(A),
    .B(B),
    .RA(RA),
    .RB(RB),
    .RD(RD),
    .OPCODE(OPCODE),
    .alu_out(Alu_out),
    .Cout(Cout),
    .OF(OF),
    .jump_taken(jump_taken),
    .jump_addr(jump_addr)
);

DReg #(.WIDTH(8)) pc_reg (
    .clk(clk),
    .reset(reset),
    .D(next_PC),
    .Q(PC)
);

DReg #(.WIDTH(8)) w_reg (
    .clk(clk),
    .reset(reset),
    .D(Alu_out),
    .Q(W_Reg)
);

DReg #(.WIDTH(2)) state_reg (
    .clk(clk),
    .reset(reset),
    .D(next_state),
    .Q(State)
);

Mux4to1 #(.WIDTH(2)) fsm_mux (
    .A(EX),
    .B(RWB),
    .C(IF),
    .D(IF),
    .sel(State),
    .Y(next_state)
);

always_comb begin
    next_PC = PC;
    
    if (State == RWB) begin
        case (OPCODE)
            4'hF: next_PC = PC;                   
            4'hE: next_PC = jump_addr; 
            4'hD: next_PC = jump_taken ? (PC + {4'b0, RD}) : (PC + 8'd1);
            default: next_PC = PC + 8'd1;
        endcase
    end
end

endmodule

module lab5_tb;
    logic clk, reset;
    logic [3:0] OPCODE;
    logic [1:0] State;
    logic [7:0] PC, Alu_out, W_Reg;
    logic Cout, OF;
    
    integer log_file;
    
    lab5 dut (
        .clk(clk), .reset(reset),
        .OPCODE(OPCODE), .State(State),
        .PC(PC), .Alu_out(Alu_out), .W_Reg(W_Reg),
        .Cout(Cout), .OF(OF)
    );
    
    initial clk = 0;
    always #5 clk = ~clk;
    
    initial begin
        log_file = $fopen("lab5_log.csv", "w");
        $fwrite(log_file, "PC, IR, OPCODE, RA, RB, RD, W_Reg, Cout, OF\n");
        
        reset = 1;
        #20;
        reset = 0;
        #1000;
        
        $fclose(log_file);
        $stop;
    end
    
    always @(posedge clk) begin
        if (!reset && State == 2'b01) begin
            $fwrite(log_file, "%h, %h, %h, %h, %h, %h, %h, %h, %h\n",
                PC,
                dut.IR,                  
                OPCODE,
                dut.RA, dut.RB, dut.RD,
                W_Reg,
                Cout, OF
            );
        end
    end
endmodule

module clk_divider #(parameter DIV = 50000)(
    input clk_in, reset,
    output logic clk_out
);

   logic [$clog2(DIV)-1:0] cnt;
   
   always_ff @(posedge clk_in or posedge reset) begin
       if (reset) begin
           cnt <= 0;
           clk_out <= 0;
       end else if (cnt == DIV / 2 - 1) begin
           cnt <= 0;
           clk_out <= ~clk_out;
       end else begin
           cnt <= cnt + 1;
       end
   end
endmodule

module seven_seg_decoder
  (input  logic [3:0] hex,
   output logic [6:0] seg);

   always_comb begin
       case (hex)
           4'h0: seg = 7'b1000000;
           4'h1: seg = 7'b1111001;
           4'h2: seg = 7'b0100100;
           4'h3: seg = 7'b0110000;
           4'h4: seg = 7'b0011001;
           4'h5: seg = 7'b0010010;
           4'h6: seg = 7'b0000010;
           4'h7: seg = 7'b1111000;
           4'h8: seg = 7'b0000000;
           4'h9: seg = 7'b0010000;
           4'hA: seg = 7'b0001000;
           4'hB: seg = 7'b0000011;
           4'hC: seg = 7'b1000110;
           4'hD: seg = 7'b0100001;
           4'hE: seg = 7'b0000110;
           4'hF: seg = 7'b0001110;
       endcase
   end
endmodule

module lab5_pv(
    input clk, SW0, SW1, KEY0, SW2, SW3, SW4, 
    output logic [6:0] SevSeg5, SevSeg4, SevSeg3, SevSeg2, SevSeg1, SevSeg0, 
    output logic LED0, LED1, LED2, LED3, LED4, LED5, LED6, LED7);

    logic slow_clk, fsm_clk;
    
    clk_divider #(.DIV(50000)) divider (.clk_in(clk), .reset(SW0), .clk_out(slow_clk));
    
    assign fsm_clk = SW1 ? KEY0 : slow_clk;

    logic [3:0] OPCODE;
    logic [1:0] State;
    logic [7:0] PC, Alu_out, W_Reg;
    logic Cout, OF;
    
    lab5 core (
        .clk(fsm_clk), .reset(SW0),
        .OPCODE(OPCODE), .State(State),
        .PC(PC), .Alu_out(Alu_out), .W_Reg(W_Reg),
        .Cout(Cout), .OF(OF)
    );

    assign {LED7, LED6, LED5, LED4, LED3, LED2, LED1, LED0} = PC;

    logic [23:0] display_value;
    logic [5:0]  display_enable;
    
    always_comb begin
        display_value  = 24'h000000;
        display_enable = 6'b000000;
        
        case ({SW4, SW3, SW2})
            3'b000: begin
                display_value  = 24'h000000;
                display_enable = 6'b111111;
            end
            3'b110: begin 
                display_value  = {16'h0000, PC};
                display_enable = 6'b000011;
            end
            3'b101: begin
                display_value = {16'h0000, W_Reg};
                display_enable = 6'b000011;
            end
            3'b011: begin
                display_value = {16'h0000, Alu_out};
                display_enable = 6'b000011;
            end
            3'b111: begin
                display_value = {20'h00000, OPCODE};
                display_enable = 6'b000001;
            end
            default: begin
                display_value = 24'h000000;
                display_enable = 6'b000000;
            end
        endcase
    end

    logic [6:0] hex0, hex1, hex2, hex3, hex4, hex5;
    seven_seg_decoder d0 (.hex(display_value[3:0]), .seg(hex0));
    seven_seg_decoder d1 (.hex(display_value[7:4]), .seg(hex1));
    seven_seg_decoder d2 (.hex(display_value[11:8]), .seg(hex2));
    seven_seg_decoder d3 (.hex(display_value[15:12]), .seg(hex3));
    seven_seg_decoder d4 (.hex(display_value[19:16]), .seg(hex4));
    seven_seg_decoder d5 (.hex(display_value[23:20]), .seg(hex5));
    
    localparam logic [6:0] NAME5 = 7'b1000001; // V
    localparam logic [6:0] NAME4 = 7'b1000001; // U
    localparam logic [6:0] NAME3 = 7'b0001010; // K
    localparam logic [6:0] NAME2 = 7'b0001000; // A
    localparam logic [6:0] NAME1 = 7'b0010010; // S
    localparam logic [6:0] NAME0 = 7'b1111001; // I
        
    always_comb begin
        if ({SW4,SW3,SW2} == 3'b000) begin
            SevSeg5 = NAME5;
            SevSeg4 = NAME4;
            SevSeg3 = NAME3;
            SevSeg2 = NAME2;
            SevSeg1 = NAME1;
            SevSeg0 = NAME0;
        end else begin
            SevSeg0 = display_enable[0] ? hex0 : 7'b1111111;
            SevSeg1 = display_enable[1] ? hex1 : 7'b1111111;
            SevSeg2 = display_enable[2] ? hex2 : 7'b1111111;
            SevSeg3 = display_enable[3] ? hex3 : 7'b1111111;
            SevSeg4 = display_enable[4] ? hex4 : 7'b1111111;
            SevSeg5 = display_enable[5] ? hex5 : 7'b1111111;
        end
    end
endmodule