mkdir -p d/e && touch d/e/needle
fdfind needle d | grep -q d/e/needle
