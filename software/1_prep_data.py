import numpy as np

# 1. Load the quantized weights and the im2col image
weights_all = np.loadtxt("conv2d_weights_quantized.txt") 
filter_0 = weights_all[0, :].astype(np.int8) 

image_im2col = np.loadtxt("mnist_image_im2col.txt").astype(np.int8)

# 2. Write the 9 weights to a hex file for Verilog
with open("weights.hex", "w") as f:
    for w in filter_0:
        # Convert numpy int8 to python int FIRST to prevent overflow
        val = int(w)
        hex_val = format(val & 0xFF, '02X')
        f.write(f"{hex_val}\n")

# 3. Write the image data to a hex file (Window by window)
# image_im2col is shape (9, 676). We want to write out 676 windows of 9 pixels.
# Each column is a window, so we iterate over the columns (.T makes it shape (676, 9))
with open("image.hex", "w") as f:
    for window in image_im2col.T: 
        for pixel in window:
            val = int(pixel)
            hex_val = format(val & 0xFF, '02X')
            f.write(f"{hex_val}\n")

print(f"Generated weights.hex (9 bytes) successfully!")
print(f"Generated image.hex (676 windows * 9 bytes = 6084 bytes) successfully!")