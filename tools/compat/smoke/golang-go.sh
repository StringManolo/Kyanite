export GOCACHE=$PWD/cache GOPATH=$PWD/gopath GOTOOLCHAIN=local
printf 'module ky\n\ngo 1.21\n' > go.mod
printf 'package main\n\nimport (\n\t"fmt"\n\t"strings"\n)\n\nfunc main() { fmt.Println(strings.ToUpper("go42")) }\n' > main.go
go vet ./...
go build -o a .
./a | grep -x GO42
