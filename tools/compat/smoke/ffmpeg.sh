ffmpeg -v error -f lavfi -i testsrc=duration=1:size=64x64:rate=5 a.mp4
ffprobe -v error -show_entries stream=width -of csv=p=0 a.mp4 | grep -x 64
