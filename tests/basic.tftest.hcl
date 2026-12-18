mock_provider "aws" {
  mock_resource "aws_dynamodb_table" {
    defaults = {
      arn          = "arn:aws:dynamodb:ca-central-1:123456789012:table/dynamodb-test"
      id           = "dynamodb-test"
      name         = "dynamodb-test"
      stream_arn   = "arn:aws:dynamodb:ca-central-1:123456789012:table/dynamodb-test/stream/2026-12-03"
      stream_label = "2026-12-03"
    }
  }
}

variables {
  name        = "dynamodb-test"
  environment = "test"
  hash_key    = "HashKey"
  range_key   = "RangeKey"
}

run "validate_module" {
  command = plan
}
