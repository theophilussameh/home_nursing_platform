import 'package:flutter/material.dart';

import '../../../core/colors/colors.dart';
import '../../nurse_services/models/services_model.dart';
import '../../patient_screens/shared_widgets/custom_widget.dart';

String arabicDigits(Object value) {
  const latin = '0123456789';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  final buffer = StringBuffer();
  for (final ch in value.toString().split('')) {
    final i = latin.indexOf(ch);
    buffer.write(i == -1 ? ch : arabic[i]);
  }
  return buffer.toString();
}

const double kPriceMin = 50;
const double kPriceMax = 1000;
const int _priceDivisions = 95; // (١٠٠٠ - ٥٠) ÷ ٩٥ = خطوة ١٠ ج.م


class UrgentFilters {
  const UrgentFilters({this.district, this.priceRange});

  final String? district;

  final RangeValues? priceRange;

  bool get isActive => district != null || priceRange != null;

  UrgentFilters withDistrict(String? value) =>
      UrgentFilters(district: value, priceRange: priceRange);

  UrgentFilters withPriceRange(RangeValues? value) =>
      UrgentFilters(district: district, priceRange: value);

  bool matches({required String serviceDistrict, required double servicePrice}) {
    final d = district;
    if (d != null && serviceDistrict != d) return false;

    final p = priceRange;
    if (p != null) {
      if (p.start > kPriceMin && servicePrice < p.start) return false;
      if (p.end < kPriceMax && servicePrice > p.end) return false;
    }
    return true;
  }
}

String priceFilterLabel(RangeValues? range) {
  if (range == null) return 'كل الأسعار';
  final plus = range.end >= kPriceMax ? '+' : '';
  return '${arabicDigits(range.start.round())}-'
      '${arabicDigits(range.end.round())}$plus ج.م';
}


class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));

    return Material(
      color: kSelectedBg,
      shape: shape,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: kNavy,
                  ),
                ),
              ),
              const Icon(Icons.keyboard_arrow_down, color: kBlue, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}


const _sheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
);

Future<({String? value})?> showAreaFilterSheet(
    BuildContext context, {
      required String city,
      required String? selected,
      List<String> districts = assiutAreas,
    }) {
  return showModalBottomSheet<({String? value})>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: _sheetShape,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.7,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'اختاري المنطقة',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                city,
                style: const TextStyle(fontSize: 12.5, color: kGrey),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    _AreaOption(
                      label: 'كل المناطق',
                      selected: selected == null,
                      onTap: () => Navigator.pop(ctx, (value: null)),
                    ),
                    for (final d in districts)
                      _AreaOption(
                        label: d,
                        selected: selected == d,
                        onTap: () => Navigator.pop(ctx, (value: d)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _AreaOption extends StatelessWidget {
  const _AreaOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? kBlue : kNavy,
                ),
              ),
            ),
            if (selected) const Icon(Icons.check, color: kBlue, size: 20),
          ],
        ),
      ),
    );
  }
}

Future<({RangeValues? value})?> showPriceFilterSheet(
    BuildContext context, {
      required RangeValues? selected,
    }) {
  return showModalBottomSheet<({RangeValues? value})>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: _sheetShape,
    builder: (_) => _PriceSheet(initial: selected),
  );
}

class _PriceSheet extends StatefulWidget {
  const _PriceSheet({this.initial});

  final RangeValues? initial;

  @override
  State<_PriceSheet> createState() => _PriceSheetState();
}

class _PriceSheetState extends State<_PriceSheet> {
  static const _full = RangeValues(kPriceMin, kPriceMax);

  late RangeValues _values = widget.initial ?? _full;

  bool get _isFull => _values.start <= kPriceMin && _values.end >= kPriceMax;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'السعر',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: kNavy,
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                priceFilterLabel(_isFull ? null : _values),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: kBlue,
                ),
              ),
            ),
            const SizedBox(height: 6),
            RangeSlider(
              values: _values,
              min: kPriceMin,
              max: kPriceMax,
              divisions: _priceDivisions,
              activeColor: kBlue,
              inactiveColor: kSelectedBg,
              onChanged: (v) => setState(() => _values = v),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${arabicDigits(kPriceMin.round())} ج.م',
                  style: const TextStyle(fontSize: 12, color: kGrey),
                ),
                Text(
                  '${arabicDigits(kPriceMax.round())}+ ج.م',
                  style: const TextStyle(fontSize: 12, color: kGrey),
                ),
              ],
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              text: 'تطبيق',
              onPressed: () => Navigator.pop(
                context,
                (value: _isFull ? null : _values),
              ),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context, (value: null)),
                child: const Text(
                  'كل الأسعار',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: kGrey,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
