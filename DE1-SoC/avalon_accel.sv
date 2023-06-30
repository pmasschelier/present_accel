module avalon_accel(
	input  clk,
	input  reset_n,
	// target interface
	input         avs_write,
	input  [31:0] avs_writedata,
	output [31:0] avs_readdata,
	input  [4:0]  avs_address,
	// initiator interface
	output        avm_write,
	output        avm_read,
	input         avm_waitrequest,
	output [31:0] avm_writedata,
	input  [31:0] avm_readdata,
	output logic [31:0] avm_address,
	// interrupt
	output logic irq
);

/*******************************
* Registers
  R0  -> K0
  R1  -> K1
  R2  -> K2
  R3  -> K3
  R4  -> src
  R5  -> dest
  R6  -> num
  R7  -> ctrl/status
*******************************/
logic[31:0] R[0:7];

// Aliases
wire[3:0][31:0] key_reg  = {R[3],R[2],R[1],R[0]};
wire[31:0]      src_addr_reg = R[4];
wire[31:0]     dest_addr_reg = R[5];
wire[31:0]       num_blk_reg = R[6];
wire[31:0]          ctrl_reg = R[7];


enum logic [3: 0] { IDLE, R1, R2, START_CALC, CALC, W1, W2, IRQ } state;
logic[31: 0] counter;

wire end_dma = (counter + 1 == num_blk_reg);
wire write_back;

// Avalon Target interface to update the registers
wire[2: 0] reg_index = avs_address[4:2];

always_ff @(posedge clk or negedge reset_n)
	if(!reset_n)
		for(int i=0; i<8;i++)
			R[i] <= '0;
	else if(avs_write)
		R[reg_index] <= avs_writedata;

wire busy = (state != IDLE && state != IRQ);
assign avs_readdata = (reg_index != 7) ? R[reg_index] : {31'd0, busy};


always_ff @(posedge clk or negedge reset_n)
	if(!reset_n) begin
		state <= IDLE;
		counter <= 0;
	end
	else
		case(state)
			IDLE: begin
				counter <= '0;
				if(ctrl_reg == 1)
					state <= R1;
			end
			R1: if(!avm_waitrequest) state <= R2;
			R2: if(!avm_waitrequest) state <= START_CALC;
			START_CALC: state <= CALC;
			CALC: if(write_back) state <= W1;
			W1: if(!avm_waitrequest) state <= W2;
			W2: if(!avm_waitrequest) begin
				state <= end_dma ? IRQ : R1;
				counter <= counter + 1;
			end
			IRQ: if(ctrl_reg == 0) state <= IDLE;
		endcase

logic [63:0] ciphertext;
logic[1:0][31:0] plaintext;

wire start_present = (state == START_CALC);

present pst(
	.clk(clk),
	.nrst(reset_n),
	.start(start_present),
	.eoc(write_back),
	.plaintext(plaintext),
	.key(key_reg),
	.ciphertext(ciphertext)
);

logic[1:0][31:0] ciphertext_reg;

always_ff @(posedge clk or negedge reset_n)
	if(!reset_n)
		ciphertext_reg <= '0;
	else if(write_back)
		ciphertext_reg <= ciphertext;

assign avm_read = (state == R1) || (state == R2);
assign avm_write = (state == W1) || (state == W2);
assign avm_writedata = state == W1 ? ciphertext_reg[0] : ciphertext_reg[1]; // little endian
assign irq = state == IRQ;

always_comb begin
	avm_address = '0;
	case(state)
		R1: avm_address = src_addr_reg + 4 * (2 * counter);
		R2: avm_address = src_addr_reg + 4 * (2 * counter + 1);
		W1: avm_address = dest_addr_reg + 4 * (2 * counter);
		W2: avm_address = dest_addr_reg + 4 * (2 * counter + 1);
	endcase
end


always_ff @(posedge clk)
	if(!avm_waitrequest) begin
		if(state == R1)
			plaintext[0] <= avm_readdata; // little endian
		else if(state == R2)
			plaintext[1] <= avm_readdata; // little endian
	end
endmodule

