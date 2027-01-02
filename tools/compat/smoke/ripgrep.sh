mkdir -p d && echo needle42 > d/f
rg -l 'needle\d+' d | grep -x d/f
