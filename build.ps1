$ErrorActionPreference = "Stop"

$bison = "C:\msys64\usr\bin\bison.exe"
$flex  = "C:\msys64\usr\bin\flex.exe"
$gcc   = "C:\msys64\ucrt64\bin\gcc.exe"

Write-Host "[1/4] Running Bison..."
& $bison -d -Wcounterexamples nova.y

Write-Host "[2/4] Running Flex..."
& $flex nova.l

Write-Host "[3/4] Compiling with GCC..."
& $gcc -Wall -Wextra lex.yy.c nova.tab.c -lm -o nova.exe

Write-Host "[4/4] Running nova.exe on input.nova -> output.txt..."
.\nova.exe input.nova | Out-File -Encoding ascii output.txt

Write-Host "Build and run complete! See output.txt."
