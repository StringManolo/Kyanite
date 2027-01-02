convert -size 8x8 xc:red a.png
identify a.png | grep -q 'PNG 8x8'
