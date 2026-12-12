/// Removes C++ line and block comments while preserving quoted strings/chars.
String stripCppComments(String source) {
  final out = StringBuffer();
  var state = 'code';
  var escaped = false;
  for (var i = 0; i < source.length; i++) {
    final ch = source[i];
    final next = i + 1 < source.length ? source[i + 1] : '';
    if (state == 'line') {
      if (ch == '\n') {
        out.write('\n');
        state = 'code';
      }
      continue;
    }
    if (state == 'block') {
      if (ch == '*' && next == '/') {
        i++;
        state = 'code';
      } else if (ch == '\n')
        out.write('\n');
      continue;
    }
    if (state == 'string' || state == 'char') {
      out.write(ch);
      if (escaped)
        escaped = false;
      else if (ch == '\\')
        escaped = true;
      else if ((state == 'string' && ch == '"') ||
          (state == 'char' && ch == "'"))
        state = 'code';
      continue;
    }
    if (ch == '/' && next == '/') {
      state = 'line';
      i++;
    } else if (ch == '/' && next == '*') {
      state = 'block';
      i++;
    } else {
      out.write(ch);
      if (ch == '"') state = 'string';
      if (ch == "'") state = 'char';
    }
  }
  return out.toString();
}
