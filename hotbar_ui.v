`default_nettype none

// draws nine 32x32 item icons at (318 + (32 + 4)*slot, 4).
module hotbar_ui (
    input wire clk,
    input wire resetn,
    input wire start,
    input wire grant,
    input wire [44:0] slot_items,
	 input wire [3:0] selected_slot,
	 
	 output wire [9:0] sprite_address,
	 output wire [4:0] sprite_item,
	 input wire [8:0] sprite_color,
	 
    output reg busy,
    output wire [9:0] VGA_x,
    output wire [8:0] VGA_y,
    output wire [8:0] VGA_color,
    output wire VGA_write
);
    localparam [9:0] FIRST_ICON_X = 10'd316;
    localparam [8:0] FIRST_ICON_Y = 9'd4;
    localparam [9:0] ICON_PITCH = 10'd36;

    reg [44:0] latched_items;
	 reg [3:0] latched_selected_slot;
    reg [3:0] slot_index;
    reg [9:0] pixel_index;

    wire [4:0] icon_x = pixel_index[4:0];
    wire [4:0] icon_y = pixel_index[9:5];
    wire [9:0] draw_x = FIRST_ICON_X + slot_index * ICON_PITCH + {5'd0, icon_x};
    wire [8:0] draw_y = FIRST_ICON_Y + {4'd0, icon_y};
    wire [4:0] current_item = latched_items[slot_index*5 +: 5];

    reg [2:0] background_palette [0:6399];
    initial $readmemh("./MIF/background_top_4x4.hex", background_palette);
    wire [5:0] background_row = draw_y[7:2];
    wire [7:0] background_col = draw_x[9:2];
    wire [12:0] background_address =
        ({7'd0, background_row} << 7) +
        ({7'd0, background_row} << 5) +
        {5'd0, background_col};
    reg [2:0] background_index;
    reg [8:0] background_color;

    always @(*) begin
        case (background_index)
            3'd0: background_color = 9'h0EF;
            3'd1: background_color = 9'h1FF;
            3'd2: background_color = 9'h092;
            3'd3: background_color = 9'h137;
            3'd4: background_color = 9'h1BF;
            3'd5: background_color = 9'h177;
            3'd6: background_color = 9'h17F;
            default: background_color = 9'h1BF;
        endcase
    end

	assign sprite_address = {icon_y, icon_x};
	assign sprite_item = current_item;

    // Align VGA coordinates, item ID, and write-enable with synchronous ROMs.
    reg [9:0] delayed_x;
    reg [8:0] delayed_y;
    reg [4:0] delayed_item;
    reg delayed_write;
	 reg delayed_selected_border;
	 
	 wire selected_border = (slot_index == latched_selected_slot) && (icon_x <= 5'd1 || icon_x >= 5'd30 || icon_y <= 5'd1 || icon_y >= 5'd30);

    always @(posedge clk) begin
        if (!resetn) begin
            latched_items <= 45'd0;
            slot_index <= 4'd0;
            pixel_index <= 10'd0;
            busy <= 1'b0;
            delayed_x <= 10'd0;
            delayed_y <= 9'd0;
            delayed_item <= 5'd0;
            delayed_write <= 1'b0;
				delayed_selected_border <= 1'b0;
            background_index <= 3'd0;
				latched_selected_slot <= 4'd0;
        end else begin
            background_index <= background_palette[background_address];
            delayed_x <= draw_x;
            delayed_y <= draw_y;
            delayed_item <= current_item;
            delayed_write <= busy && grant;
				delayed_selected_border <= selected_border;

            if (!busy) begin
                if (start && grant) begin
                    latched_items <= slot_items;
						  latched_selected_slot <= selected_slot;
                    slot_index <= 4'd0;
                    pixel_index <= 10'd0;
                    busy <= 1'b1;
                end
            end else if (grant) begin
                if (pixel_index == 10'd1023) begin
                    pixel_index <= 10'd0;
                    if (slot_index == 4'd8)
                        busy <= 1'b0;
                    else
                        slot_index <= slot_index + 1'b1;
                end else begin
                    pixel_index <= pixel_index + 1'b1;
                end
            end
        end
    end

    assign VGA_x = delayed_x;
    assign VGA_y = delayed_y;
    assign VGA_color = delayed_selected_border ? 9'b111_111_000 : 
	 (delayed_item == 5'd0 || 
	 ((delayed_item == 5'd3 ||
	 (delayed_item >= 5'd5 && delayed_item <= 5'd22)) &&
	 sprite_color == 9'h1FF)) ? background_color : sprite_color;
    assign VGA_write = delayed_write;
endmodule

`default_nettype wire

