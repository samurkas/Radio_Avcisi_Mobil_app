import 'package:flutter/material.dart';

import '../core/app_strings.dart';
import '../models/game_models.dart';
import '../theme/app_theme.dart';

class ChoiceGrid extends StatelessWidget {
  final List<CountryMeta> choices;
  final CountryMeta? selectedCountry;
  final CountryMeta correctCountry;
  final bool revealed;
  final bool enabled;
  final ValueChanged<CountryMeta> onSelect;

  const ChoiceGrid({
    super.key,
    required this.choices,
    required this.selectedCountry,
    required this.correctCountry,
    required this.revealed,
    required this.enabled,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: choices.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 86,
      ),
      itemBuilder: (context, index) {
        final z = context.zonara;
        final country = choices[index];
        final isSelected = selectedCountry == country;
        final isCorrect = country == correctCountry;

        Color bgColor = z.surface;
        Color borderColor = z.border;
        Color textColor = z.textPrimary;

        if (revealed) {
          if (isCorrect) {
            bgColor = z.emeraldSoft;
            borderColor = z.emerald;
          } else if (isSelected && !isCorrect) {
            bgColor = z.coralSoft;
            borderColor = z.coral;
          } else {
            textColor = z.textSecondary;
          }
        }

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: (enabled && !revealed) ? () => onSelect(country) : null,
            borderRadius: BorderRadius.circular(16),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: borderColor,
                  width: revealed && (isCorrect || isSelected) ? 2.0 : 1.2,
                ),
              ),
              child: Row(
                children: [
                  Text(
                    country.flag,
                    style: const TextStyle(fontSize: 25),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.countryName(country),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l.t('Seçenek ${index + 1}', 'Option ${index + 1}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: z.textSecondary,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (revealed && isCorrect)
                    Icon(
                      Icons.check_circle_rounded,
                      color: z.emerald,
                      size: 20,
                    )
                  else if (revealed && isSelected && !isCorrect)
                    Icon(
                      Icons.cancel_rounded,
                      color: z.coral,
                      size: 20,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
