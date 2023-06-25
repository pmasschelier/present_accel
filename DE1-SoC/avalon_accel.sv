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
	output [31:0] avm_address,
	// interrupt
	output  irq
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

wire start_dma = ctrl_reg;
wire end_dma;

// Avalon Target interface to update the registers
always_ff @(posedge clk or negedge reset_n)
	if(!reset_n)
		for(int i=0; i<8;i++)
			R[i] <= '0;
	else if(avs_write)
		R[avs_address[4:2]] <= avs_writedata;

assign avs_readdata = R[avs_address[4:2]];

enum logic [3: 0] { IDLE, R1, R2, START_CALC, CALC, W1, W2 } state;

always_ff @(posedge clk or negedge reset_n)
	if(!reset_n)
		state <= IDLE;
	else
		case(state)
			IDLE: if(start_dma) state <= R1;
			R1: if(!avm_waitrequest) state <= R2;
			R2: if(!avm_waitrequest) state <= CALC;
			CALC: if(end_dma) state <= W1;
			W1: if(!avm_waitrequest) state <= W2;
			W2: if(!avm_waitrequest) state <= IDLE;
		endcase

logic[31:0] ciphertext[0: 1];
logic [31:0] plaintext[0: 1];

present pst(
	.clk(clk),
	.nrst(reset_n),
	.start(start_dma),
	.eoc(end_dma),
	.plaintext(plaintext),
	.key(key_reg),
	.ciphertext(ciphertext)
);

assign avm_read = (state == R1) || (state == R2);
assign avm_write = (state == W1) || (state == W2);
assign avm_writedata = state == W1 ? ciphertext[0] : ciphertext[1];

logic[31: 0] counter;
always_comb begin
	case(state)
		R1: avm_address = src_addr_reg + 2 * counter;
		R2: avm_address = src_addr_reg + 2 * counter + 1;
		W1: avm_address = dest_addr_reg + 2 * counter;
		W2: avm_address = dest_addr_reg + 2 * counter + 1;
		default: avm_address = '0;
	endcase
end


always_ff @(posedge clk or negedge reset_n)
	if(state == IDLE)
		counter <= '0;
	else if(!avm_waitrequest && state == R1)
		plaintext[0] <= avm_readdata;
	else if(!avm_waitrequest && state == R2)
		plaintext[1] <= avm_readdata;
	else if(!avm_waitrequest && state == W1)
		avm_writedata <= ciphertext[0];
	else if(!avm_waitrequest && state == W2)
		counter <= counter + 1;

endmodule
