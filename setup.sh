#!/bin/bash
# Run this script once to generate platform files.
# It creates a temp project, copies platform dirs, then cleans up.

set -e

echo "Setting up platform files..."

TEMP_DIR=$(mktemp -d)
cd "$TEMP_DIR"
flutter create --org com.assessment --project-name chat_assessment temp_project
cd -

# Copy platform directories
for dir in android ios web linux macos windows; do
  if [ -d "$TEMP_DIR/temp_project/$dir" ]; then
    rm -rf "./$dir"
    cp -r "$TEMP_DIR/temp_project/$dir" "./$dir"
  fi
done

# Copy test directory if it doesn't exist
[ ! -f "./test/widget_test.dart" ] && cp -r "$TEMP_DIR/temp_project/test" "./test"

# Cleanup
rm -rf "$TEMP_DIR"

echo "Platform files generated. Running flutter pub get..."
flutter pub get

echo ""
echo "Setup complete! Run: flutter run"
