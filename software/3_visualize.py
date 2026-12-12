import numpy as np
import matplotlib.pyplot as plt

import os
target_file = "fpga_hardware_output.hex" if os.path.exists("fpga_hardware_output.hex") else "hardware_output.hex"
print(f"Reading output from {target_file}...")

try:
    with open(target_file, "r") as f:
        hex_lines = f.readlines()
except FileNotFoundError:
    print(f"Cannot find {target_file}. Did you run the simulation or FPGA test?")
    exit()

npu_pixels = []
for h in hex_lines:
    if not h.strip(): continue
    val = int(h.strip(), 16)
    if val > 127:
        val -= 256
    npu_pixels.append(val)

expected_pixels = 26 * 26 

if len(npu_pixels) != expected_pixels:
    print(f"Warning: Expected {expected_pixels} pixels, got {len(npu_pixels)}")

npu_image = np.array(npu_pixels[:expected_pixels]).reshape((26, 26))

image_im2col = np.loadtxt("mnist_image_im2col.txt").astype(np.int8)
weights = np.loadtxt("conv2d_weights_quantized.txt").astype(np.int8)
filter_0 = weights[0, :]
golden_pixels = np.dot(filter_0, image_im2col).reshape(26, 26)


golden_pixels_8bit = ((golden_pixels.astype(np.int32) + 128) % 256 - 128).astype(np.int8)
match_rate = np.mean(npu_image == golden_pixels_8bit) * 100
print(f"Hardware-Software Match Rate: {match_rate:.2f}%")

fig, (ax0, ax1, ax2) = plt.subplots(1, 3, figsize=(15, 5))

try:
    original_img = np.loadtxt("mnist_image_int8.txt")
    ax0.imshow(original_img, cmap='gray')
except Exception as e:
    print(f"Could not load original image: {e}")
ax0.set_title("Original Input Image (28x28)")
ax0.axis("off")

ax1.imshow(npu_image, cmap='gray')
ax1.set_title("Hardware (Verilog) Output")
ax1.axis("off")

ax2.imshow(golden_pixels, cmap='gray')
ax2.set_title("Software (Python) Reference")
ax2.axis("off")

plt.tight_layout()
plt.savefig('hardware_vs_software.png')
print("Saved visualization to hardware_vs_software.png")
plt.show()