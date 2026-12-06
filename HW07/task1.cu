#include <cstdlib>
#include <iostream>
#include <random>
#include <vector>

#include <cuda_runtime.h>

#include "matmul.cuh"

// Fills A and B on the host, copies them to the device, times one call of
// mm (matmul_1/2/3) with CUDA events, and prints C[0], C[n*n-1], time (ms).
// Only the first and last elements of C are copied back, so the host never
// needs a full copy of C (saves 1 GB for double at n = 2^14).
template <typename T, typename Dist, typename MatmulFn>
void run(unsigned int n, unsigned int block_dim, Dist dist, MatmulFn mm) {
  size_t total = (size_t)n * n;
  size_t bytes = total * sizeof(T);

  std::random_device rd;
  std::mt19937 gen(rd());
  std::vector<T> hA(total), hB(total);
  for (size_t i = 0; i < total; i++) {
    hA[i] = dist(gen);
    hB[i] = dist(gen);
  }

  T *dA, *dB, *dC;
  cudaMalloc(&dA, bytes);
  cudaMalloc(&dB, bytes);
  cudaMalloc(&dC, bytes);
  cudaMemcpy(dA, hA.data(), bytes, cudaMemcpyHostToDevice);
  cudaMemcpy(dB, hB.data(), bytes, cudaMemcpyHostToDevice);

  cudaEvent_t start, stop;
  cudaEventCreate(&start);
  cudaEventCreate(&stop);

  cudaEventRecord(start);
  mm(dA, dB, dC, n, block_dim);
  cudaEventRecord(stop);
  cudaEventSynchronize(stop);

  float time = 0.0f;
  cudaEventElapsedTime(&time, start, stop);

  T first, last;
  cudaMemcpy(&first, dC, sizeof(T), cudaMemcpyDeviceToHost);
  cudaMemcpy(&last, dC + total - 1, sizeof(T), cudaMemcpyDeviceToHost);

  std::cout << first << "\n";
  std::cout << last << "\n";
  std::cout << time << "\n";

  cudaEventDestroy(start);
  cudaEventDestroy(stop);
  cudaFree(dA);
  cudaFree(dB);
  cudaFree(dC);
}

int main(int argc, char *argv[]) {
  if (argc != 3) {
    std::cerr << "Usage: ./task1 <n> <block_dim>\n";
    return 1;
  }

  unsigned int n = std::strtoul(argv[1], nullptr, 10);
  unsigned int block_dim = std::strtoul(argv[2], nullptr, 10);

  // ints in [-10, 10]: |C| <= 100 * 2^14, far from int overflow
  run<int>(n, block_dim, std::uniform_int_distribution<int>(-10, 10), matmul_1);
  run<float>(n, block_dim, std::uniform_real_distribution<float>(-1.0f, 1.0f),
             matmul_2);
  run<double>(n, block_dim, std::uniform_real_distribution<double>(-1.0, 1.0),
              matmul_3);

  return 0;
}
