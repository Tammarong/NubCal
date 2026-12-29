class StepCount {
  const StepCount(this.steps, {this.distanceMeters});

  final int steps;
  final double? distanceMeters;
}

enum WalkingAccess { allowed, denied, unavailable }
