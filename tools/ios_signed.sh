#!/bin/sh
# Signed device build of the iOS export, from the project root:  sh tools/ios_signed.sh
# The team comes from the signing certificate in this Mac's keychain, so it never has to be written into the repo.
# Uses the provisioning profile already on the Mac. Add --refresh when the profile is missing, expired or older than
# the certificate: Xcode then registers what it needs with your Apple account and fetches a new one.
# With --project it stops after exporting build/ios/rift.xcodeproj, ready to open in Xcode and press Run.
set -e
refresh= only=
[ "$1" = --refresh ] && refresh=-allowProvisioningUpdates
[ "$1" = --project ] && only=1
team=$(security find-certificate -c "Apple Development" -p | openssl x509 -noout -subject -nameopt multiline | sed -n 's/ *organizationalUnitName *= *//p')
test -n "$team" || { echo "No Apple Development certificate in the keychain"; exit 1; }
mkdir -p build/ios
"${GODOT:-godot}" --path game --headless --audio-driver Dummy --export-release iOS ../build/ios/rift.xcodeproj
sed -i '' "s/0000000000/$team/g" build/ios/rift.xcodeproj/project.pbxproj
[ -z "$only" ] || { echo "Ready: build/ios/rift.xcodeproj"; exit 0; }
cd build/ios
DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}" xcodebuild -quiet -project rift.xcodeproj -scheme rift \
	-configuration Release -destination 'generic/platform=iOS' -derivedDataPath derived $refresh \
	CODE_SIGN_STYLE=Automatic CODE_SIGN_IDENTITY="Apple Development" PROVISIONING_PROFILE_SPECIFIER="" DEVELOPMENT_TEAM="$team" build
app=$(find derived/Build/Products/Release-iphoneos -maxdepth 1 -name '*.app' | head -n 1)
codesign --verify --deep --strict "$app"
echo "Signed: build/ios/$app"
