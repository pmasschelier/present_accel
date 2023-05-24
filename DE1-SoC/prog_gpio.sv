module prog_gpio (
    input clk,
    input reset_n,
    input avs_write,
    input [4:0] avs_address,
    input [31:0] avs_writedata,
    output logic [31:0] avs_readdata,
    input [31:0] pio_i,
    output [31:0] pio_o,
    output logic irq
);

// data :
// en écriture modifie le registre de sortie
// en lecture récupère la valeur des entrées
logic [31:0] data_in;
logic [31:0] data_out;
// enable
// chaque bit permet de dire si la pin correspondante est utilisée
logic [31:0] enable;
// mask
// pour chaque pin (en entrée), si le bit correspondant est à 1, une interruption peut être générée
logic [31:0] irq_mask;
// pol
// pour chaque pin (en entrée), si le bit correspondant est à 1, l’interruption est générée sur niveau bas
logic [31:0] irq_pol;
// ack
// une écriture (quelle que soit la valeur) remet à zéro la sortie d’interruption
// en lecture aucun effet
wire irq_ack = avs_write & (avs_address == 5'h10);
wire irq_sig = |((irq_pol ^ data_in) & enable & irq_mask);

always_ff @(posedge clk or negedge reset_n)
	if(!reset_n)
		irq <= 0;
	else
		if(irq_ack) irq <= 0;
		else if(irq_sig) irq <= 1;

always_comb begin 
	case(avs_address)
		5'h0: avs_readdata = data_in;
		5'h4: avs_readdata = enable;
		5'h8: avs_readdata = irq_mask;
		5'hc: avs_readdata = irq_pol;
		default: avs_readdata = '0;
	endcase
end


always_ff @(posedge clk or negedge reset_n)
	if (!reset_n) begin 
		data_out <= '0;
		enable <= '0;
		irq_mask <= '0;
		irq_pol <= '0;
	end
	else if (avs_write) 
	case(avs_address)
		5'h0: data_out <= enable & avs_writedata;
		5'h4: enable <= avs_writedata;
		5'h8: irq_mask <= avs_writedata;
		5'hc: irq_pol <= avs_writedata;
	endcase

// Connexion des 10 bits de poids faible seront aussi connectés à la sortie leds
assign pio_o = data_out;
assign data_in = pio_i & 10'h3ff;


endmodule
