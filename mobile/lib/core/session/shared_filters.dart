import '../utils/period.dart';

class SharedFilters {
  PeriodFilters value = PeriodFilters.initial();

  void reset() => value = PeriodFilters.initial();
}
