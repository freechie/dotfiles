#include <stdio.h>
#include <stdlib.h>
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/hidsystem/IOHIDLib.h>

#pragma clang diagnostic ignored "-Wdeprecated-declarations"

static int open_hid(io_connect_t *connect) {
  io_service_t service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(kIOHIDSystemClass));
  if (service == IO_OBJECT_NULL) {
    return 1;
  }
  kern_return_t kr = IOServiceOpen(service, mach_task_self(), kIOHIDParamConnectType, connect);
  IOObjectRelease(service);
  return kr == KERN_SUCCESS ? 0 : 1;
}

static int read_speed(io_connect_t connect, double *speed) {
  kern_return_t kr = IOHIDGetAccelerationWithKey(connect, CFSTR("HIDMouseAcceleration"), speed);
  return kr == KERN_SUCCESS ? 0 : 1;
}

static int write_speed(io_connect_t connect, double speed) {
  kern_return_t kr = IOHIDSetAccelerationWithKey(
      connect, CFSTR("HIDMouseAcceleration"), speed);
  if (kr != KERN_SUCCESS) {
    return 1;
  }
  CFNumberRef number =
      CFNumberCreate(kCFAllocatorDefault, kCFNumberDoubleType, &speed);
  CFPreferencesSetValue(CFSTR("com.apple.mouse.scaling"), number,
                        kCFPreferencesAnyApplication, kCFPreferencesCurrentUser,
                        kCFPreferencesAnyHost);
  Boolean saved = CFPreferencesSynchronize(kCFPreferencesAnyApplication,
                                           kCFPreferencesCurrentUser,
                                           kCFPreferencesAnyHost);
  CFRelease(number);
  return saved ? 0 : 1;
}

int main(int argc, char **argv) {
  io_connect_t connect = MACH_PORT_NULL;
  if (open_hid(&connect) != 0) {
    fprintf(stderr, "could not open the mouse driver\n");
    return 1;
  }

  if (argc < 2) {
    double speed = 0;
    int failed = read_speed(connect, &speed);
    IOServiceClose(connect);
    if (failed) {
      fprintf(stderr, "could not read the tracking speed\n");
      return 1;
    }

    printf("%.4f\n", speed);
    return 0;
  }

  char *end = NULL;
  double speed = strtod(argv[1], &end);
  if (end == argv[1] || *end != '\0') {
    fprintf(stderr, "usage: mouse-speed [speed]\n");
    IOServiceClose(connect);
    return 2;
  }

  int failed = write_speed(connect, speed);
  IOServiceClose(connect);
  if (failed) {
    fprintf(stderr, "could not set the tracking speed\n");
    return 1;
  }
  printf("%.4f\n", speed);
  return 0;
}
