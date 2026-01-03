//////////////////////////////////////////////////////////////////////////////////////////
//                       DESIGN  /////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////

module router_v3 (input clk , rst_n , valid_i , por_sel , input [7:0] data_in ,
                  output valid_p0 , valid_p1 , output [7:0] p0_out , output [15:0] p1_out);


reg [7:0] input_r , p0_out_r;
reg valid_1r , valid_2r;
reg [15:0] p1_out_r ;
reg bit_idle = 0 , bit_mid = 0 ;

reg p0_sel , p1_sel , p1_sel_mid;
  


typedef enum logic[1:0] {IDLE , P0_OUT , P1_MID , P1_OUT} states ;
states cur_state , next_state ; 

// INPUT FLOP STAGE 

  
always@(posedge clk or negedge rst_n) begin
  if(!rst_n) begin 
    input_r <= 'b0;
  end
  else begin
    if(valid_i) begin
      input_r <= data_in ;
    end
  end
end

// OUTPUT VALID SIGNALS 
  
always@(posedge clk or negedge rst_n) begin
  if(!rst_n) begin 
    valid_1r <= 'b0;
    valid_2r <= 'b0;
  end
  else begin
    if(p0_sel) begin
      valid_1r <= 'b1 ;
    end
    else if (p1_sel) begin
      valid_2r <= 'b1;
    end
    else begin
      valid_1r <= 'b0;
      valid_2r <= 'b0;
    end
  end
end

// OUTPUT FLOP DATA

always @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin
    p0_out_r <= 'b0;
    p1_out_r <= 'b0;
  end 
  else begin
    if(p0_sel) begin
        p0_out_r <= input_r ;
    end
    else if (p1_sel) begin
       p1_out_r[15:8] <= input_r;
    end 
    else if (p1_sel_mid) begin
       p1_out_r[7:0] <= input_r;
    end  
  end 
end

// FSM FOR CONTROL SIGNALS 

always_comb begin
   
   p0_sel     = 0 ;
   p1_sel_mid = 0 ;
   p1_sel     = 0 ; 
   next_state  = cur_state; 
   case(cur_state) 
     IDLE : begin
        if(valid_i && !por_sel ) begin
            next_state = P0_OUT ;
        end 
        else if((valid_i && por_sel) && bit_idle) begin
            next_state = P1_OUT ;
            bit_idle = 'b0 ;
        end
        else if((valid_i && por_sel) && !bit_idle) begin
            next_state = P1_MID ;
            bit_idle = 'b1 ;
        end
        
     end 
     P0_OUT : begin 

        p0_sel = 'b1 ;
        if(valid_i && !por_sel) begin
            next_state = P0_OUT;
        end 
        else if((valid_i && por_sel) && bit_mid) begin
            next_state = P1_OUT;
            bit_mid = 'b0;
            bit_idle = 'b0 ;
        end 
        else if((valid_i && por_sel) && !bit_mid) begin
            next_state = P1_MID;
            bit_mid = 'b1;
        end 
        

     end 

    P1_MID : begin
        p1_sel_mid = 1 ; 
        if(valid_i && por_sel) begin
            next_state = P1_OUT ;
        end 
        else if (valid_i && !por_sel) begin
            next_state = P0_OUT ;
            bit_mid = 'b1;
        end 
        
    end

    P1_OUT : begin
        p1_sel = 1 ; 
        if(valid_i && !por_sel) begin
            next_state = P0_OUT ;
        end 
        else if (valid_i && por_sel) begin
            next_state = P1_MID;
        end 
       
    end 
   endcase
end 


always @(posedge clk or negedge rst_n ) begin
    if(!rst_n) begin
        cur_state <= IDLE ;
    end 
    else begin
         cur_state <= next_state ; 
    end 
end 

assign valid_p0 = valid_1r ; 
assign p0_out   = valid_1r ? p0_out_r : 'bx ; 
assign valid_p1 = valid_2r ;
assign p1_out   = valid_2r ? p1_out_r : 'bx ;

endmodule : router_v3

// PROCEDURAL TB 

module tb_top();
  logic p0_valid;
  logic p1_valid;
  logic [7:0] p0_data;
  logic [15:0] p1_data;
  logic clk;
  logic rst_n;
  logic valid_i;
  logic por_sel;
  logic [7:0] ip_data;
 
  router_v3 h_router_v3(.clk(clk) ,
                        .rst_n(rst_n) ,
                        .valid_i(valid_i),
                        .por_sel(por_sel),
                        .data_in(ip_data),
                        .valid_p0(p0_valid),
                        .valid_p1(p1_valid),
                        .p0_out(p0_data) ,
                        .p1_out(p1_data));
  
  initial begin
    clk= 1'b0;
    forever begin
      #5;
      clk = ~clk;
    end
  end
  
  initial begin
    #300;
    $finish;
  end
  
  initial begin
    @(posedge clk);
    valid_i = 1'b0;
    por_sel = 1'b0;
    rst_n =1'b0;
    repeat(2)
      @(posedge clk);
    rst_n = 1'b1;
  end 
  
  initial begin
    repeat(4)
      @(posedge clk);
    p1_direct_test();
    //p0_direct_test();
    //random_test_1();
   //p1_p0_direct_test();
  end
  
  task p0_direct_test();
    repeat(10) begin
      valid_i = 1'b1;
      por_sel = 1'b0;
      ip_data = $urandom_range(255,0);
      @(posedge clk);
    end
    valid_i = 1'b0;
  endtask : p0_direct_test
  
  
    task p1_direct_test();
      repeat(10) begin
      valid_i = 1'b1;
      por_sel = 1'b1;
      ip_data = $urandom_range(255,0);
      @(posedge clk);
    end
    valid_i = 1'b0;
  endtask : p1_direct_test
  
     task p1_p0_direct_test();
    //repeat(10) begin
      valid_i = 1'b1;
      por_sel = 1'b1;
      ip_data = $urandom_range(255,0);
      @(posedge clk);
      valid_i = 1'b1;
      por_sel = 1'b0;
      ip_data = $urandom_range(255,0);
      @(posedge clk);
      valid_i = 1'b1;
      por_sel = 1'b1;
      ip_data = $urandom_range(255,0);
      @(posedge clk);
    //end
    valid_i = 1'b0;
  endtask : p1_p0_direct_test
  
  task random_test();
    repeat(20) begin
      valid_i = 1'b1;
      por_sel = $urandom();
      ip_data = $urandom_range(255,0);
      @(posedge clk);
    end
    valid_i = 1'b0;
  endtask : random_test
  
   task random_test_1();
    repeat(20) begin
      valid_i = $urandom();
      por_sel = $urandom();
      ip_data = $urandom_range(255,0);
      @(posedge clk);
    end
    valid_i = 1'b0;
  endtask : random_test_1
  /*
  initial  set_waveform_signals();  
 task set_waveform_signals();
   $dumpvars(0,tb_top.i_router_1_x_2);
    //$dumpvars(0,tb_top.op_vif);
  endtask
  */
endmodule
