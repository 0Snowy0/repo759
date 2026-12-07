#!/usr/bin/env bash
#SBATCH -p instruction
#SBATCH -J HW07_task1_bd
#SBATCH -t 0-00:30:00
#SBATCH -o task1_bd-%j.out -e task1_bd-%j.err
#SBATCH --gres=gpu:1 -c 1
#SBATCH --mem=12G

module load nvidia/cuda
nvcc task1.cu matmul.cu -Xcompiler -O3 -Xcompiler -Wall -Xptxas -O3 -std c++17 -o task1_bd

# Part c: best block_dim at n = 2^14. Each line: block_dim  t_int  t_float  t_double
out="task1_blockdim.dat"
: > $out
# 4 runs last: it is the slowest, and lines are written as each run finishes
for bd in 8 16 32 4; do
  t=$(./task1_bd 16384 $bd | sed -n '3p;6p;9p' | xargs)
  echo "$bd $t" >> $out
done
