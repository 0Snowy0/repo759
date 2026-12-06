#include <utility>

#include "reduce.cuh"

// Reduction #4, "first add during global load".
//
// In Reduction #3 (sequential addressing) half of the threads go idle on the
// very first step of the shared-memory loop. Here each block covers
// 2 * blockDim.x input elements instead, and every thread adds its two
// elements together while loading them from global memory. So the same
// number of blocks does twice the work, and the first loop step is no longer
// wasted, which halves the number of blocks we need.
//
// The tree in shared memory then uses sequential addressing (thread tid adds
// tid + half), so active threads stay contiguous: no divergence within a warp
// until fewer than 32 threads are left, and no shared-memory bank conflicts.
// 'active' is rounded up at each step, so threads_per_block does not have to
// be a power of 2.
//
// Uses only dynamically allocated shared memory: blockDim.x floats.
__global__ void reduce_kernel(float *g_idata, float *g_odata, unsigned int n) {
  extern __shared__ float sdata[];

  unsigned int tid = threadIdx.x;
  unsigned int i = blockIdx.x * (blockDim.x * 2) + tid;

  float sum = 0.0f;
  if (i < n) {
    sum = g_idata[i];
  }
  if (i + blockDim.x < n) {
    sum += g_idata[i + blockDim.x];  // the "first add"
  }
  sdata[tid] = sum;
  __syncthreads();

  for (unsigned int active = blockDim.x; active > 1;) {
    unsigned int half = (active + 1) / 2;
    if (tid + half < active) {
      sdata[tid] += sdata[tid + half];
    }
    __syncthreads();
    active = half;
  }

  if (tid == 0) {
    g_odata[blockIdx.x] = sdata[0];
  }
}

// Calls reduce_kernel until a single value is left. Each pass shrinks the
// array from n to ceil(n / (2 * threads_per_block)) partial sums. After each
// pass the input/output pointers are swapped, so the partial sums become the
// next pass's input and the caller's *input always points at the latest
// result: when the loop ends, (*input)[0] is the full sum. No part of the sum
// is computed on the host.
__host__ void reduce(float **input, float **output, unsigned int N,
                     unsigned int threads_per_block) {
  unsigned int n = N;
  size_t shmem = threads_per_block * sizeof(float);
  while (n > 1) {
    unsigned int blocks = (n + 2 * threads_per_block - 1) / (2 * threads_per_block);
    reduce_kernel<<<blocks, threads_per_block, shmem>>>(*input, *output, n);
    std::swap(*input, *output);
    n = blocks;
  }
  cudaDeviceSynchronize();
}
