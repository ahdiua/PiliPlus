#Requires -Version 7.4

# Checks the tag and channel handed to the build and passes them on as step
# outputs. The tag must point to the checked-out commit.

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

function Stop-Release([string]$Message) {
    Write-Host "::error::$Message"
    exit 1
}

$tag = $env:RELEASE_INPUT_TAG
$prerelease = $env:RELEASE_PRERELEASE
if ([string]::IsNullOrEmpty($tag)) {
    Stop-Release 'Release tag is required.'
}
if ($prerelease -cnotin 'true', 'false') {
    Stop-Release 'Invalid release channel.'
}

$looksPre = $tag.EndsWith('-pre', [StringComparison]::Ordinal)
$looksPreview = $looksPre -or $tag.Contains('.preview-', [StringComparison]::Ordinal) -or
    $tag.StartsWith('preview-', [StringComparison]::Ordinal)
if (($prerelease -ceq 'true' -and -not $looksPre) -or ($prerelease -ceq 'false' -and $looksPreview)) {
    Stop-Release 'Release tag does not match its channel.'
}

$commit = git rev-parse HEAD
$tagged = & { $PSNativeCommandUseErrorActionPreference = $false; git rev-parse --verify --quiet "refs/tags/$tag^{commit}" }
if ($LASTEXITCODE -ne 0 -or $tagged -cne $commit) {
    Stop-Release 'Release tag does not point to the checked-out commit.'
}

# Check under the shared Android job lock, including on workflow reruns.
# A failed upload with no usable APK can still be retried.
if ([string]::IsNullOrEmpty($env:GH_REPO)) {
    Stop-Release 'Repository is required.'
}
$existing = gh api --paginate "repos/$env:GH_REPO/releases" --jq '.[] | select(any(.assets[]; .state == "uploaded" and .size > 0 and (.name | endswith("_arm64-v8a.apk")))) | [.tag_name, .draft] | @tsv'
if ($LASTEXITCODE -ne 0) {
    Stop-Release 'Cannot check existing releases.'
}
foreach ($row in $existing) {
    $existingTag, $draft = $row -split "`t", 2
    if ($existingTag -cne $tag) { continue }
    if ($draft -ceq 'true') {
        # The release action uploads assets before publishing a stable
        # release. Never overwrite that APK or publish an unverified draft.
        Stop-Release "Unpublished draft for $tag contains an APK. Verify the artifact and commit $commit at https://github.com/$env:GH_REPO/releases and publish the existing draft. Do not push a new tag."
    }
    Stop-Release "An ARM64 APK already exists for $tag. Push a new tag instead."
}

Add-Content -LiteralPath $env:GITHUB_OUTPUT -Value "tag=$tag", "name=$tag", "prerelease=$prerelease", "commit=$commit"
