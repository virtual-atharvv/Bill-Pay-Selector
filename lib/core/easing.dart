/// Cubic overshoot easing used for ring spawn pop and winner swell.
double easeOutBack(double t) {
  const c = 1.70158;
  final u = t - 1.0;
  return 1.0 + (c + 1.0) * u * u * u + c * u * u;
}
