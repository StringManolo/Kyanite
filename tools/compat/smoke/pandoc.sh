printf '# Title\n\n| a | b |\n|---|---|\n| 1 | 2 |\n' > a.md
pandoc -s a.md -o a.html
grep -q '<table' a.html
pandoc a.md -o a.docx
pandoc a.docx -t plain | grep -q Title
