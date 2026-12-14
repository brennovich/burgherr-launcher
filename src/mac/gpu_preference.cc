#include <IOKit/IOKitLib.h>

#include "src/gpu_preference.h"

// Creating a Metal device for the discrete GPU in this process switches the
// display to it. Reading the IOKit registry creates no device.
bool ShouldForceHighPerformanceGpu() {
  io_iterator_t iterator;
  if (IOServiceGetMatchingServices(kIOMainPortDefault,
                                   IOServiceMatching("IOAccelerator"),
                                   &iterator) != KERN_SUCCESS) {
    return false;
  }
  int gpus = 0;
  for (io_object_t gpu; (gpu = IOIteratorNext(iterator)); ++gpus) {
    IOObjectRelease(gpu);
  }
  IOObjectRelease(iterator);
  return gpus > 1;
}
