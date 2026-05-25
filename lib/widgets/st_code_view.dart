// Simple ST (Structured Text) syntax-highlighted code view
// Highlights: keywords, comments, strings, numbers, FB names

import 'package:flutter/material.dart';

class StCodeView extends StatelessWidget {
  final String code;

  const StCodeView({super.key, required this.code});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0D1117),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      padding: const EdgeInsets.all(12),
      child: SelectableText.rich(
        TextSpan(children: _highlight(code)),
        style: const TextStyle(
          fontFamily: 'Consolas',
          fontSize: 12,
          height: 1.6,
        ),
      ),
    );
  }

  static const _keywords = {
    'VAR', 'END_VAR', 'VAR_INPUT', 'VAR_OUTPUT', 'VAR_IN_OUT',
    'FUNCTION_BLOCK', 'END_FUNCTION_BLOCK', 'FUNCTION', 'END_FUNCTION',
    'PROGRAM', 'END_PROGRAM', 'IF', 'THEN', 'ELSE', 'ELSIF', 'END_IF',
    'CASE', 'OF', 'END_CASE', 'FOR', 'TO', 'BY', 'DO', 'END_FOR',
    'WHILE', 'END_WHILE', 'REPEAT', 'UNTIL', 'END_REPEAT', 'RETURN',
    'EXIT', 'TRUE', 'FALSE', 'NOT', 'AND', 'OR', 'XOR',
    'BOOL', 'INT', 'UINT', 'DINT', 'UDINT', 'LREAL', 'REAL', 'STRING',
    'LWORD', 'WORD', 'BYTE', 'AXIS_REF',
  };

  static const _fbNames = {
    'MC_Power', 'MC_Home', 'MC_MoveAbsolute', 'MC_MoveRelative',
    'MC_MoveVelocity', 'MC_Stop', 'MC_Halt', 'MC_GearIn', 'MC_GearOut',
    'MC_CamIn', 'MC_CamOut', 'MC_CamTableSelect', 'MC_Reset',
    'MC_ReadActualPosition', 'MC_ReadAxisError',
  };

  List<InlineSpan> _highlight(String code) {
    final spans = <InlineSpan>[];
    final lines = code.split('\n');

    for (int li = 0; li < lines.length; li++) {
      final line = lines[li];
      // Comment line
      if (line.trimLeft().startsWith('(*') || line.trimLeft().startsWith('//')) {
        spans.add(TextSpan(
          text: '$line\n',
          style: const TextStyle(color: Color(0xFF6A9955)),
        ));
        continue;
      }

      final tokens = _tokenize(line);
      for (final token in tokens) {
        spans.add(TextSpan(
          text: token.text,
          style: TextStyle(color: _colorForToken(token)),
        ));
      }
      spans.add(const TextSpan(text: '\n'));
    }

    return spans;
  }

  List<_Token> _tokenize(String line) {
    final tokens = <_Token>[];
    int i = 0;
    while (i < line.length) {
      // Inline comment
      if (i + 1 < line.length && line[i] == '(' && line[i + 1] == '*') {
        final end = line.indexOf('*)', i + 2);
        final text = end < 0 ? line.substring(i) : line.substring(i, end + 2);
        tokens.add(_Token(text, _TokenType.comment));
        i = end < 0 ? line.length : end + 2;
        continue;
      }
      if (i + 1 < line.length && line[i] == '/' && line[i + 1] == '/') {
        tokens.add(_Token(line.substring(i), _TokenType.comment));
        break;
      }
      // String
      if (line[i] == "'") {
        final end = line.indexOf("'", i + 1);
        final text = end < 0 ? line.substring(i) : line.substring(i, end + 1);
        tokens.add(_Token(text, _TokenType.string));
        i = end < 0 ? line.length : end + 1;
        continue;
      }
      // Word (identifier or keyword)
      if (_isLetter(line[i])) {
        int j = i;
        while (j < line.length && (_isLetter(line[j]) || _isDigit(line[j]))) j++;
        final word = line.substring(i, j);
        if (_keywords.contains(word)) {
          tokens.add(_Token(word, _TokenType.keyword));
        } else if (_fbNames.contains(word)) {
          tokens.add(_Token(word, _TokenType.fbName));
        } else if (word[0] == word[0].toUpperCase() && word.length > 1) {
          tokens.add(_Token(word, _TokenType.typeName));
        } else {
          tokens.add(_Token(word, _TokenType.identifier));
        }
        i = j;
        continue;
      }
      // Number
      if (_isDigit(line[i]) ||
          (line[i] == '-' && i + 1 < line.length && _isDigit(line[i + 1]))) {
        int j = i + 1;
        while (j < line.length && (_isDigit(line[j]) || line[j] == '.')) j++;
        tokens.add(_Token(line.substring(i, j), _TokenType.number));
        i = j;
        continue;
      }
      // Operator / punctuation
      tokens.add(_Token(line[i], _TokenType.other));
      i++;
    }
    return tokens;
  }

  bool _isLetter(String c) => RegExp(r'[a-zA-Z_]').hasMatch(c);
  bool _isDigit(String c) => RegExp(r'[0-9]').hasMatch(c);

  Color _colorForToken(_Token token) {
    switch (token.type) {
      case _TokenType.keyword:    return const Color(0xFF569CD6);
      case _TokenType.fbName:     return const Color(0xFF4EC9B0);
      case _TokenType.typeName:   return const Color(0xFF4EC9B0);
      case _TokenType.identifier: return const Color(0xFF9CDCFE);
      case _TokenType.number:     return const Color(0xFFB5CEA8);
      case _TokenType.string:     return const Color(0xFFCE9178);
      case _TokenType.comment:    return const Color(0xFF6A9955);
      case _TokenType.other:      return const Color(0xFFD4D4D4);
    }
  }
}

enum _TokenType { keyword, fbName, typeName, identifier, number, string, comment, other }

class _Token {
  final String text;
  final _TokenType type;
  const _Token(this.text, this.type);
}
