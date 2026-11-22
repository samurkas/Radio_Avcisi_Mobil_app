import 'package:flutter/material.dart';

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
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: choices.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.62,
      ),
      itemBuilder: (context, index) {
        final country = choices[index];
        final isSelected = selectedCountry == country;
        final isCorrect = country == correctCountry;

        Color bgColor = AppColors.surface;
        Color borderColor = AppColors.border;
        Color textColor = AppColors.textPrimary;

        if (revealed) {
          if (isCorrect) {
            bgColor = AppColors.emeraldSoft;
            borderColor = AppColors.emerald;
          } else if (isSelected && !isCorrect) {
            bgColor = AppColors.coralSoft;
            borderColor = AppColors.coral;
          } else {
            textColor = AppColors.textSecondary;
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
                    style: const TextStyle(fontSize: 26),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          country.nameTr,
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
                          'Seçenek ${index + 1}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (revealed && isCorrect)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.emerald,
                      size: 20,
                    )
                  else if (revealed && isSelected && !isCorrect)
                    const Icon(
                      Icons.cancel_rounded,
                      color: AppColors.coral,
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
