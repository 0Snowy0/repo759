#!/usr/bin/env bash
#SBATCH -p instruction
#SBATCH -J HW07_task1
#SBATCH -t 0-01:00:00
#SBATCH -o task1-%j.out -e task1-%j.err
#SBATCH --gres=gpu:1 -c 1
#SBATCH --mem=12G

module load nvidia/cuda
nvcc task1.cu matmul.cu -Xcompiler -O3 -Xcompiler -Wall -Xptxas -O3 -std c++17 -o task1

# Part b: time vs n. Each line: n  t_int  t_float  t_double   (ms)
# task1 prints first, last, time for int, float, double -> times are lines 3, 6, 9
for bd in 32 16; do
  out="task1_${bd}.dat"
  : > $out
  for i in {5..14}; do
    n=$((2**i))
    t=$(./task1 $n $bd | sed -n '3p;6p;9p' | xargs)
    echo "$n $t" >> $out
  done
done

# Part c: best block_dim at n = 2^14. Each line: block_dim  t_int  t_float  t_double
out="task1_blockdim.dat"
: > $out
for bd in 4 8 16 32; do
  t=$(./task1 16384 $bd | sed -n '3p;6p;9p' | xargs)
  echo "$bd $t" >> $out
done

# Sanity check with n not a multiple of block_dim (first/last for all 3 types)
./task1 1025 32
