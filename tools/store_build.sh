#!/bin/sh
# App Store builds, from the project root:  sh tools/store_build.sh ios PROFILE
# PROFILE is the App Store provisioning profile for the game. Leaves build/store/rift.ipa, signed
# and ready for `xcrun altool --upload-package`. Uploads nothing itself.
# The team and identities come from the keychain, so neither is written into the repo; on GitHub they are masked in the log.
set -eu
kind=$1 profile=$2
godot="${GODOT:-godot}"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
out="$PWD/build/store"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
test -f "$profile" || { echo "No profile at $profile"; exit 1; }

security cms -D -i "$profile" > "$tmp/profile.plist" 2>/dev/null
field(){ plutil -extract "$1" raw "$tmp/profile.plist"; }
team=$(field TeamIdentifier.0) name=$(field Name) uuid=$(field UUID)
[ -z "${GITHUB_ACTIONS:-}" ] || echo "::add-mask::$team"
# Identities by hash: their names hold the owner and the team.
identity(){ security find-identity -v | awk -v n="\"$1:" 'index($0,n){print $2; exit}'; }
app_id=$(identity "Apple Distribution")
test -n "$app_id" || { echo "No Apple Distribution certificate in the keychain"; exit 1; }
rm -rf "$out/$kind"
mkdir -p "$out/$kind"

case $kind in
ios)
	bundle=$(field Entitlements.application-identifier); bundle=${bundle#*.}
	for d in "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles" "$HOME/Library/MobileDevice/Provisioning Profiles"; do
		mkdir -p "$d"; cp "$profile" "$d/$uuid.mobileprovision"
	done
	"$godot" --path game --headless --audio-driver Dummy --export-release iOS "$out/ios/rift.xcodeproj"
	cd "$out/ios"
	xcodebuild -quiet -project rift.xcodeproj -scheme rift -configuration Release \
		-destination 'generic/platform=iOS' -derivedDataPath derived -archivePath rift.xcarchive \
		CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="$app_id" PROVISIONING_PROFILE_SPECIFIER="$uuid" DEVELOPMENT_TEAM="$team" archive
	opt="$tmp/options.plist"
	plutil -create xml1 "$opt"
	plutil -insert method -string app-store-connect "$opt"
	plutil -insert signingStyle -string manual "$opt"
	plutil -insert signingCertificate -string "$app_id" "$opt"
	plutil -insert teamID -string "$team" "$opt"
	plutil -insert manageAppVersionAndBuildNumber -bool false "$opt"
	plutil -insert provisioningProfiles -dictionary "$opt"
	/usr/libexec/PlistBuddy -c "Add :provisioningProfiles:$bundle string $name" "$opt"
	xcodebuild -quiet -exportArchive -archivePath rift.xcarchive -exportOptionsPlist "$opt" -exportPath ipa
	mv ipa/*.ipa "$out/rift.ipa"
	echo "Built build/store/rift.ipa";;
*) echo "usage: store_build.sh ios PROFILE"; exit 2;;
esac
