import re

# Read the file
with open('lib/screens/event_detail_screen.dart', 'r', encoding='utf-8') as f:
    content = f.read()

# Replace standalone 'event.' with 'widget.event.' but avoid 'widget.widget.event.'
content = re.sub(r'(?<!widget\.)event\.', 'widget.event.', content)

# Write back to file
with open('lib/screens/event_detail_screen.dart', 'w', encoding='utf-8') as f:
    f.write(content)

print("Fixed event references")
