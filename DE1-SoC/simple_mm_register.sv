module  simple_mm_register(
  input  clk,
  input  reset_n,
  input  avs_write,
  input  [31:0] avs_writedata,
  output [31:0] avs_readdata,
  output [9:0]  leds
);

logic[31:0] R;

// Connexion de l'interface Avalon à la sortie du registre
assign avs_readdata = R;
// Connexion des 10 bits de poids faible seront aussi connectés à la sortie leds
assign leds  = R[9:0];

always_ff @(posedge clk or negedge reset_n)
  if(!reset_n)
    R <= '0;
  else if(avs_write)
    R <= avs_writedata;

endmodule