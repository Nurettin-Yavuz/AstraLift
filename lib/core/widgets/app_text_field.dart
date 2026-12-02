import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';

/// Tek tip radius, odaklanma kenarligi ve editoryal tipografi sunan
/// standart AstraLift form giris alani.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.initialValue,
    this.label,
    this.hint,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.onChanged,
    this.onFieldSubmitted,
    this.onTap,
    this.inputFormatters,
    this.autovalidateMode,
    this.radius = AppRadius.md,
    this.fillColor,
    this.focusedBorderColor,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? initialValue;
  final String? label;
  final String? hint;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final FormFieldValidator<String>? validator;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final VoidCallback? onTap;
  final List<TextInputFormatter>? inputFormatters;
  final AutovalidateMode? autovalidateMode;
  final double radius;
  final Color? fillColor;
  final Color? focusedBorderColor;

  @override
  Widget build(BuildContext context) {
    final BorderRadius borderRadius = BorderRadius.circular(radius);
    final Color resolvedFocusColor =
        focusedBorderColor ?? context.secondaryColor;
    final Color resolvedBorderColor = context.surfaceBorderColor;
    final Color resolvedDangerColor = context.dangerColor;

    OutlineInputBorder buildBorder(Color color, {double width = 1.0}) {
      return OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      initialValue: initialValue,
      validator: validator,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: obscureText ? 1 : maxLines,
      minLines: minLines,
      maxLength: maxLength,
      enabled: enabled,
      readOnly: readOnly,
      autofocus: autofocus,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      onTap: onTap,
      inputFormatters: inputFormatters,
      autovalidateMode: autovalidateMode,
      style: AppFonts.nunito(
        color: context.textColor,
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      cursorColor: resolvedFocusColor,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: fillColor ?? context.cardColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 16,
        ),
        labelStyle: AppFonts.nunito(
          color: context.mutedTextColor,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: AppFonts.nunito(
          color: resolvedFocusColor,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: AppFonts.nunito(
          color: context.mutedTextColor.withValues(alpha: 0.7),
          fontSize: 14,
        ),
        errorStyle: AppFonts.nunito(
          color: resolvedDangerColor,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        border: buildBorder(resolvedBorderColor),
        enabledBorder: buildBorder(resolvedBorderColor),
        disabledBorder: buildBorder(resolvedBorderColor.withValues(alpha: 0.5)),
        focusedBorder: buildBorder(resolvedFocusColor, width: 1.5),
        errorBorder: buildBorder(resolvedDangerColor),
        focusedErrorBorder: buildBorder(resolvedDangerColor, width: 1.5),
      ),
    );
  }
}
