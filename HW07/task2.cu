#include <cstdlib>
#include <iostream>
#include <random>
#include <vector>

#include <cuda_runtime.h>

#include "reduce.cuh"

int main(int argc, char *argv[]) {
  if (argc != 3) {
    std::cerr << "Usage: ./task2 <N> <threads_per_block>\n";
    return 1;
  }

  unsigned int N = std::strtoul(argv[1], nullptr, 10);
  unsigned int threads_per_block = std::strtoul(argv[2], nullptr, 10);

  std::random_device rd;
  std::mt19937 gen(rd());
  std::uniform_real_distribution<float> dist(-1.0f, 1.0f);
  std::vector<float> h_in(N);
  for (unsigned int i = 0; i < N; i++) {
    h_in[i] = dist(gen);
  }

  // Output only needs one slot per block of the first kernel call.
  unsigned int first_blocks =
      (N + 2 * threads_per_block - 1) / (2 * threads_per_block);

  float *d_in, *d_out;
  cudaMalloc(&d_in, (size_t)N * sizeof(float));
  cudaMalloc(&d_out, (size_t)first_blocks * sizeof(float));
  cudaMemcpy(d_in, h_in.data(), (size_t)N * sizeof(float),
             cudaMemcpyHostToDevice);

  cudaEvent_t start, stop;
  cudaEventCreate(&start);
  cudaEventCreate(&stop);

  cudaEventRecord(start);
  reduce(&d_in, &d_out, N, threads_per_block);
  cudaEventRecord(stop);
  cudaEventSynchronize(stop);

  float time = 0.0f;
  cudaEventElapsedTime(&time, start, stop);

  // reduce() swaps the pointers, so d_in now points at the buffer holding the sum.
  float sum = 0.0f;
  cudaMemcpy(&sum, d_in, sizeof(float), cudaMemcpyDeviceToHost);

  std::cout << sum << "\n";
  std::cout << time << "\n";

  cudaEventDestroy(start);
  cudaEventDestroy(stop);
  cudaFree(d_in);
  cudaFree(d_out);
  return 0;
}
