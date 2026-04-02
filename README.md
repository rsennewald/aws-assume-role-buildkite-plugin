AWS AssumeRole Buildkite Plugin
===============================

A [Buildkite plugin](https://buildkite.com/docs/agent/plugins) to assume an IAM Role using an environment hook.

Credentials for the assumed role are placed in the environment as `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`, where they will be found by standard AWS tools and SDKs.

The assumed role session expires after one hour, which is the default and maximum duration for the [AssumeRole API](http://docs.aws.amazon.com/STS/latest/APIReference/API_AssumeRole.html).

**Note:** This plugin runs as an environment hook, which executes early in the Buildkite job lifecycle. For non-vendored plugins, this runs before checkout. For vendored plugins (committed into your repo), the environment hook runs after checkout since the plugin source must be checked out first.

Example
-------

```yml
steps:
  - command: bin/ci-aws-thing
    plugins:
      - cultureamp/aws-assume-role#v0.1.0:
          role-arn: "arn:aws:iam::123456789012:role/example-role"
```

Options
-------

### `role-arn` (required, unless `role` is set)

The ARN of the IAM Role to assume. The build agent must already be authenticated (e.g. EC2 instance role) and have `sts:AssumeRole` permission for the role being assumed.

Exactly one of `role-arn` or `role` must be provided. If both are set, the plugin will fail with an error.

### `role` (required, unless `role-arn` is set)

Backward-compatible alias for `role-arn`. Prefer `role-arn` for clarity.

### `duration` (optional)

The duration (in seconds) to assume the role for. Must be a positive integer. Defaults to 3600 (1 hour).

### `region` (optional)

Exports `AWS_REGION` and `AWS_DEFAULT_REGION` with the value you set. If not set the values of `AWS_REGION` and `AWS_DEFAULT_REGION` will not be changed.

### `credential-name-prefix` (optional)

Prefix the default AWS credential environment variable names with a specific string. This is useful when you have multiple AWS credentials in your environment and you want to avoid conflicts. The prefix must contain only letters, digits, and underscores.

For example, by setting `credential-name-prefix: MY_PREFIX_` the plugin will export `MY_PREFIX_AWS_ACCESS_KEY_ID`, `MY_PREFIX_AWS_SECRET_ACCESS_KEY` and `MY_PREFIX_AWS_SESSION_TOKEN` instead of the default `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` and `AWS_SESSION_TOKEN`.

```yml
steps:
  - command: bin/ci-aws-thing
    plugins:
      - cultureamp/aws-assume-role#v0.1.0:
          role-arn: "arn:aws:iam::123456789012:role/example-role"
          credential-name-prefix: "MY_PREFIX_"
```

Development
-----------

Tests are written using bats with bats-mock and a docker compose file is provided to simplify testing.
To run tests: `docker-compose run tests`

References
----------

* [Creating a Role to Delegate Permissions to an IAM User](http://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_create_for-user.html)
* [Requesting Temporary Security Credentials](http://docs.aws.amazon.com/IAM/latest/UserGuide/id_credentials_temp_request.html#stsapi_comparison)
* [AWS STS AssumeRole API](http://docs.aws.amazon.com/STS/latest/APIReference/API_AssumeRole.html)
* [Checking the Maximum Session Duration for a Role](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_use.html#id_roles_use_view-role-max-session)

License
-------

MIT (see [LICENSE](LICENSE))
