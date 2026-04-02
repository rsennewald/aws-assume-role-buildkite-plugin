#!/usr/bin/env bats

load "${BATS_PLUGIN_PATH:-$BATS_PATH}/load.bash"

# Uncomment to enable stub debugging
# export AWS_STUB_DEBUG=/dev/tty

ROLE_ARN="arn:aws:iam::123456789012:role/test-role"
STS_STUB="sts assume-role --output json --role-arn ${ROLE_ARN} --role-session-name aws-assume-role-buildkite-plugin-42 --duration-seconds 3600 --query Credentials : cat tests/sts.json"

teardown() {
  unstub aws 2>/dev/null || true
}

@test "calls aws sts and exports AWS_ env vars using role" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="$ROLE_ARN"

  stub aws "$STS_STUB"

  run "$PWD/hooks/environment"

  assert_output --partial "~~~ Assuming IAM role $ROLE_ARN ..."
  assert_output --partial "Exported session credentials"
  assert_output --partial "AWS_ACCESS_KEY_ID=baz*"
  assert_output --partial "AWS_SECRET_ACCESS_KEY=(3 chars)"
  assert_output --partial "AWS_SESSION_TOKEN=(3 chars)"

  assert_success
}

@test "calls aws sts and exports AWS_ env vars using role-arn" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE_ARN="$ROLE_ARN"

  stub aws "$STS_STUB"

  run "$PWD/hooks/environment"

  assert_output --partial "~~~ Assuming IAM role $ROLE_ARN ..."
  assert_output --partial "Exported session credentials"
  assert_output --partial "AWS_ACCESS_KEY_ID=baz*"
  assert_output --partial "AWS_SECRET_ACCESS_KEY=(3 chars)"
  assert_output --partial "AWS_SESSION_TOKEN=(3 chars)"

  assert_success
}

@test "fails when both role and role-arn are set" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="arn:aws:iam::111111111111:role/role-a"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE_ARN="arn:aws:iam::222222222222:role/role-b"

  run "$PWD/hooks/environment"

  assert_output --partial "Both 'role-arn' and 'role' are set"
  assert_failure
}

@test "fails when no role is provided" {
  export BUILDKITE_BUILD_NUMBER="42"

  run "$PWD/hooks/environment"

  assert_output --partial "Missing role ARN"
  assert_failure
}

@test "fails when role ARN has invalid format" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="not-an-arn"

  run "$PWD/hooks/environment"

  assert_output --partial "Invalid role ARN: must start with 'arn:'"
  assert_failure
}

@test "fails when build number is missing" {
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="$ROLE_ARN"

  run "$PWD/hooks/environment"

  assert_output --partial "Missing BUILDKITE_BUILD_NUMBER"
  assert_failure
}

@test "fails when duration is not a positive integer" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="$ROLE_ARN"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_DURATION="notanumber"

  run "$PWD/hooks/environment"

  assert_output --partial "Invalid duration: must be a positive integer"
  assert_failure
}

@test "failure to assume role" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="$ROLE_ARN"

  stub aws "sts assume-role --output json --role-arn ${ROLE_ARN} --role-session-name aws-assume-role-buildkite-plugin-42 --duration-seconds 3600 --query Credentials : echo 'Not authorized to perform sts:AssumeRole' >&2; false"

  run "$PWD/hooks/environment"

  assert_output --partial "Not authorized to perform sts:AssumeRole"
  assert_failure
}

@test "fails on invalid JSON from STS" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="$ROLE_ARN"

  stub aws "sts assume-role --output json --role-arn ${ROLE_ARN} --role-session-name aws-assume-role-buildkite-plugin-42 --duration-seconds 3600 --query Credentials : echo 'this is not json'"

  run "$PWD/hooks/environment"

  assert_failure
}

@test "calls aws sts with custom duration" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="$ROLE_ARN"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_DURATION="43200"

  stub aws "sts assume-role --output json --role-arn ${ROLE_ARN} --role-session-name aws-assume-role-buildkite-plugin-42 --duration-seconds 43200 --query Credentials : cat tests/sts.json"

  run "$PWD/hooks/environment"

  assert_output --partial "~~~ Assuming IAM role $ROLE_ARN ..."
  assert_output --partial "Exported session credentials"
  assert_output --partial "AWS_SECRET_ACCESS_KEY=(3 chars)"
  assert_output --partial "AWS_SESSION_TOKEN=(3 chars)"

  assert_success
}

@test "passes in a custom region" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="$ROLE_ARN"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_REGION="eu-central-1"

  stub aws "$STS_STUB"

  run "$PWD/hooks/environment"
  assert_output --partial "~~~ Assuming IAM role $ROLE_ARN ..."
  assert_output --partial "AWS_DEFAULT_REGION=eu-central-1"
  assert_output --partial "AWS_REGION=eu-central-1"

  assert_success
}

@test "does not pass in a custom region" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="$ROLE_ARN"

  stub aws "$STS_STUB"

  run "$PWD/hooks/environment"
  assert_output --partial "~~~ Assuming IAM role $ROLE_ARN ..."
  refute_output --partial "AWS_DEFAULT_REGION="
  refute_output --partial "AWS_REGION="

  assert_success
}

@test "exports prefixed credentials with credential-name-prefix" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="$ROLE_ARN"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_CREDENTIAL_NAME_PREFIX="MY_PREFIX_"

  stub aws "$STS_STUB"

  run "$PWD/hooks/environment"

  assert_output --partial "~~~ Assuming IAM role $ROLE_ARN ..."
  assert_output --partial "Exported session credentials"
  assert_output --partial "MY_PREFIX_AWS_ACCESS_KEY_ID=baz*"
  assert_output --partial "MY_PREFIX_AWS_SECRET_ACCESS_KEY=(3 chars)"
  assert_output --partial "MY_PREFIX_AWS_SESSION_TOKEN=(3 chars)"

  assert_success
}

@test "exports unprefixed credentials when no credential-name-prefix is set" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="$ROLE_ARN"

  stub aws "$STS_STUB"

  run "$PWD/hooks/environment"

  assert_output --partial "AWS_ACCESS_KEY_ID=baz*"
  refute_output --partial "_AWS_ACCESS_KEY_ID"

  assert_success
}

@test "explicit empty credential-name-prefix behaves as unprefixed" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="$ROLE_ARN"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_CREDENTIAL_NAME_PREFIX=""

  stub aws "$STS_STUB"

  run "$PWD/hooks/environment"

  assert_output --partial "AWS_ACCESS_KEY_ID=baz*"
  refute_output --partial "_AWS_ACCESS_KEY_ID"

  assert_success
}

@test "rejects invalid credential-name-prefix" {
  export BUILDKITE_BUILD_NUMBER="42"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="$ROLE_ARN"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_CREDENTIAL_NAME_PREFIX='$(evil)'

  run "$PWD/hooks/environment"

  assert_output --partial "Invalid credential-name-prefix"
  assert_failure
}

@test "uses AWS_ASSUME_ROLE_ARN env var when set" {
  export BUILDKITE_BUILD_NUMBER="42"
  export AWS_ASSUME_ROLE_ARN="arn:aws:iam::123456789012:role/env-role"

  stub aws "sts assume-role --output json --role-arn arn:aws:iam::123456789012:role/env-role --role-session-name aws-assume-role-buildkite-plugin-42 --duration-seconds 3600 --query Credentials : cat tests/sts.json"

  run "$PWD/hooks/environment"

  assert_output --partial "~~~ Assuming IAM role arn:aws:iam::123456789012:role/env-role ..."
  assert_success
}

@test "AWS_ASSUME_ROLE_ARN takes precedence over plugin role config" {
  export BUILDKITE_BUILD_NUMBER="42"
  export AWS_ASSUME_ROLE_ARN="arn:aws:iam::111111111111:role/env-role"
  export BUILDKITE_PLUGIN_AWS_ASSUME_ROLE_ROLE="arn:aws:iam::222222222222:role/plugin-role"

  stub aws "sts assume-role --output json --role-arn arn:aws:iam::111111111111:role/env-role --role-session-name aws-assume-role-buildkite-plugin-42 --duration-seconds 3600 --query Credentials : cat tests/sts.json"

  run "$PWD/hooks/environment"

  assert_output --partial "~~~ Assuming IAM role arn:aws:iam::111111111111:role/env-role ..."
  refute_output --partial "222222222222"
  assert_success
}
