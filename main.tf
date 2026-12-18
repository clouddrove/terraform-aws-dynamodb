#Module      : Label
#Description : This terraform module is designed to generate consistent label names and tags
#              for resources. You can use terraform-labels to implement a strict naming
#              convention.
module "labels" {
  source      = "clouddrove/labels/aws"
  version     = "1.3.1"
  name        = var.name
  repository  = var.repository
  environment = var.environment
  managedby   = var.managedby
  attributes  = var.attributes
  label_order = var.label_order
  extra_tags  = var.tags
}

locals {
  enabled = var.enabled && var.create_table

  attributes = concat(
    [
      {
        name = var.range_key
        type = var.range_key_type
      },
      {
        name = var.hash_key
        type = var.hash_key_type
      }
    ],
    var.dynamodb_attributes
  )

  # Remove the first map from the list if no `range_key` is provided
  from_index = length(var.range_key) > 0 ? 0 : 1

  attributes_final = slice(local.attributes, local.from_index, length(local.attributes))
}

resource "null_resource" "global_secondary_index_names" {
  count = (local.enabled ? 1 : 0) * length(var.global_secondary_index_map)

  # Convert the multi-item `global_secondary_index_map` into a simple `map` with just one item `name` since `triggers` does not support `lists` in `maps` (which are used in `non_key_attributes`)
  # See `examples/complete`
  # https://www.terraform.io/docs/providers/aws/r/dynamodb_table.html#non_key_attributes-1
  triggers = {
    "name" = var.global_secondary_index_map[count.index]["name"]
  }
}

resource "null_resource" "local_secondary_index_names" {
  count = (local.enabled ? 1 : 0) * length(var.local_secondary_index_map)

  # Convert the multi-item `local_secondary_index_map` into a simple `map` with just one item `name` since `triggers` does not support `lists` in `maps` (which are used in `non_key_attributes`)
  # See `examples/complete`
  # https://www.terraform.io/docs/providers/aws/r/dynamodb_table.html#non_key_attributes-1
  triggers = {
    "name" = var.local_secondary_index_map[count.index]["name"]
  }
}

#Module      : DynamoDB Table
#Description : Provides a DynamoDB table resource
resource "aws_dynamodb_table" "default" {
  count                    = local.enabled ? 1 : 0
  name                     = module.labels.id
  billing_mode             = var.billing_mode
  read_capacity            = var.billing_mode == "PROVISIONED" ? var.autoscale_min_read_capacity : null
  write_capacity           = var.billing_mode == "PROVISIONED" ? var.autoscale_min_write_capacity : null
  hash_key                 = var.hash_key
  range_key                = var.range_key
  region                   = var.region
  table_class              = var.table_class
  restore_date_time        = var.restore_date_time
  restore_source_name      = var.restore_source_name
  restore_source_table_arn = var.restore_source_table_arn
  restore_to_latest_time   = var.restore_to_latest_time
  stream_enabled           = length(var.replicas) > 0 ? true : var.enable_streams
  stream_view_type         = length(var.replicas) > 0 || var.enable_streams ? var.stream_view_type : ""

  deletion_protection_enabled = var.deletion_protection_enabled


  server_side_encryption {
    enabled     = var.enable_encryption
    kms_key_arn = var.server_side_encryption_kms_key_arn
  }

  point_in_time_recovery {
    enabled                 = var.enable_point_in_time_recovery
    recovery_period_in_days = var.point_in_time_recovery_period_in_days
  }

  dynamic "on_demand_throughput" {
    for_each = length(var.on_demand_throughput) > 0 ? [var.on_demand_throughput] : []
    content {
      max_read_request_units  = try(on_demand_throughput.value.max_read_request_units, null)
      max_write_request_units = try(on_demand_throughput.value.max_write_request_units, null)
    }
  }

  dynamic "warm_throughput" {
    for_each = length(var.warm_throughput) > 0 ? [var.warm_throughput] : []
    content {
      read_units_per_second  = try(warm_throughput.value.read_units_per_second, null)
      write_units_per_second = try(warm_throughput.value.write_units_per_second, null)
    }
  }

  dynamic "import_table" {
    for_each = length(var.import_table) > 0 ? [var.import_table] : []
    content {
      input_format           = import_table.value.input_format
      input_compression_type = try(import_table.value.input_compression_type, null)

      dynamic "input_format_options" {
        for_each = try([import_table.value.input_format_options], [])

        content {
          dynamic "csv" {
            for_each = try([input_format_options.value.csv], [])

            content {
              delimiter   = try(csv.value.delimiter, null)
              header_list = try(csv.value.header_list, null)
            }
          }
        }
      }
      s3_bucket_source {
        bucket       = import_table.value.bucket
        bucket_owner = try(import_table.value.bucket_owner, null)
        key_prefix   = try(import_table.value.key_prefix, null)
      }
    }
  }

  dynamic "global_table_witness" {
    for_each = var.global_table_witness != null ? [var.global_table_witness] : []
    content {
      region_name = global_table_witness.value.region_name
    }
  }

  timeouts {
    create = lookup(var.timeouts, "create", null)
    update = lookup(var.timeouts, "update", null)
    delete = lookup(var.timeouts, "delete", null)
  }

  lifecycle {
    ignore_changes = [
      read_capacity,
      write_capacity
    ]
  }

  dynamic "attribute" {
    for_each = local.attributes_final
    content {
      name = attribute.value.name
      type = attribute.value.type
    }
  }

  dynamic "global_secondary_index" {
    for_each = var.global_secondary_index_map
    content {
      hash_key           = global_secondary_index.value.hash_key
      name               = global_secondary_index.value.name
      non_key_attributes = lookup(global_secondary_index.value, "non_key_attributes", null)
      projection_type    = global_secondary_index.value.projection_type
      range_key          = lookup(global_secondary_index.value, "range_key", null)
      read_capacity      = lookup(global_secondary_index.value, "read_capacity", null)
      write_capacity     = lookup(global_secondary_index.value, "write_capacity", null)

      dynamic "on_demand_throughput" {
        for_each = try([global_secondary_index.value.on_demand_throughput], [])
        content {
          max_read_request_units  = try(on_demand_throughput.value.max_read_request_units, null)
          max_write_request_units = try(on_demand_throughput.value.max_write_request_units, null)
        }
      }

      dynamic "warm_throughput" {
        for_each = try([global_secondary_index.value.warm_throughput], [])
        content {
          read_units_per_second  = try(warm_throughput.value.read_units_per_second, null)
          write_units_per_second = try(warm_throughput.value.write_units_per_second, null)
        }
      }
    }
  }

  dynamic "local_secondary_index" {
    for_each = var.local_secondary_index_map
    content {
      name               = local_secondary_index.value.name
      non_key_attributes = lookup(local_secondary_index.value, "non_key_attributes", null)
      projection_type    = local_secondary_index.value.projection_type
      range_key          = local_secondary_index.value.range_key
    }
  }

  dynamic "replica" {
    for_each = var.replicas
    content {
      region_name            = try(replica.value.region_name, replica.value)
      kms_key_arn            = try(replica.value.kms_key_arn, null)
      point_in_time_recovery = try(replica.value.point_in_time_recovery, null)
      consistency_mode       = try(replica.value.consistency_mode, null)
    }
  }

  dynamic "ttl" {
    for_each = var.ttl_enabled ? [1] : []
    content {
      attribute_name = var.ttl_attribute
      enabled        = var.ttl_enabled
    }
  }

  tags = module.labels.tags
}

resource "aws_dynamodb_resource_policy" "default" {
  count        = local.enabled && var.resource_policy != null ? 1 : 0
  region       = var.region
  resource_arn = join("", aws_dynamodb_table.default[*].arn)
  policy       = var.resource_policy
}

#Module      : DynamoDB autoscaler
#Description : Provides an Application AutoScaling ScalableTarget resource.
resource "aws_appautoscaling_target" "read_target" {
  count              = var.enabled && var.enable_autoscaler ? 1 : 0
  max_capacity       = var.autoscale_max_read_capacity
  min_capacity       = var.autoscale_min_read_capacity
  resource_id        = format("table/%s", join("", aws_dynamodb_table.default[*].name))
  scalable_dimension = "dynamodb:table:ReadCapacityUnits"
  service_namespace  = "dynamodb"
}

#Module      : DynamoDB autoscaler
#Description : Provides an Application AutoScaling ScalableTarget resource.
resource "aws_appautoscaling_target" "read_target_index" {
  for_each           = var.enabled && var.enable_autoscaler ? toset(var.dynamodb_indexes) : toset([])
  max_capacity       = var.autoscale_max_read_capacity
  min_capacity       = var.autoscale_min_read_capacity
  resource_id        = format("table/%s/index/%s", join("", aws_dynamodb_table.default[*].name), each.key)
  scalable_dimension = "dynamodb:index:ReadCapacityUnits"
  service_namespace  = "dynamodb"
}

#Module      : DynamoDB autoscaler Policy
#Description : Provides an Application AutoScaling Policy resource.
resource "aws_appautoscaling_policy" "read_policy" {
  count       = var.enabled && var.enable_autoscaler ? 1 : 0
  name        = format("DynamoDBReadCapacityUtilization:%s", join("", aws_appautoscaling_target.read_target[*].id))
  policy_type = "TargetTrackingScaling"
  resource_id = join("", aws_appautoscaling_target.read_target[*].resource_id)

  scalable_dimension = join("", aws_appautoscaling_target.read_target[*].scalable_dimension)
  service_namespace  = join("", aws_appautoscaling_target.read_target[*].service_namespace)

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "DynamoDBReadCapacityUtilization"
    }

    target_value = var.autoscale_read_target
  }
}
#Module      : DynamoDB autoscaler Policy
#Description : Provides an Application AutoScaling Policy resource.
resource "aws_appautoscaling_policy" "read_policy_index" {
  for_each = var.enabled && var.enable_autoscaler ? toset(var.dynamodb_indexes) : toset([])

  name = format("DynamoDBReadCapacityUtilization:%s", aws_appautoscaling_target.read_target_index[each.key].id)

  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.read_target_index[each.key].resource_id
  scalable_dimension = aws_appautoscaling_target.read_target_index[each.key].scalable_dimension
  service_namespace  = aws_appautoscaling_target.read_target_index[each.key].service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "DynamoDBReadCapacityUtilization"
    }

    target_value = var.autoscale_read_target
  }
}

#Module      : DynamoDB autoscaler
#Description : Provides an Application AutoScaling ScalableTarget resource.
resource "aws_appautoscaling_target" "write_target" {
  count              = var.enabled && var.enable_autoscaler ? 1 : 0
  max_capacity       = var.autoscale_max_write_capacity
  min_capacity       = var.autoscale_min_write_capacity
  resource_id        = format("table/%s", join("", aws_dynamodb_table.default[*].name))
  scalable_dimension = "dynamodb:table:WriteCapacityUnits"
  service_namespace  = "dynamodb"
}

#Module      : DynamoDB autoscaler
#Description : Provides an Application AutoScaling ScalableTarget resource.
resource "aws_appautoscaling_target" "write_target_index" {
  for_each           = var.enabled && var.enable_autoscaler ? toset(var.dynamodb_indexes) : toset([])
  max_capacity       = var.autoscale_max_write_capacity
  min_capacity       = var.autoscale_min_write_capacity
  resource_id        = format("table/%s/index/%s", join("", aws_dynamodb_table.default[*].name), each.key)
  scalable_dimension = "dynamodb:index:WriteCapacityUnits"
  service_namespace  = "dynamodb"
}
#Module      : DynamoDB autoscaler Policy
#Description : Provides an Application AutoScaling Policy resource.
resource "aws_appautoscaling_policy" "write_policy" {
  count       = var.enabled && var.enable_autoscaler ? 1 : 0
  name        = format("DynamoDBWriteCapacityUtilization:%s", join("", aws_appautoscaling_target.write_target[*].id))
  policy_type = "TargetTrackingScaling"
  resource_id = join("", aws_appautoscaling_target.write_target[*].resource_id)

  scalable_dimension = join("", aws_appautoscaling_target.write_target[*].scalable_dimension)
  service_namespace  = join("", aws_appautoscaling_target.write_target[*].service_namespace)

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "DynamoDBWriteCapacityUtilization"
    }

    target_value = var.autoscale_write_target
  }
}

#Module      : DynamoDB autoscaler Policy
#Description : Provides an Application AutoScaling Policy resource.
resource "aws_appautoscaling_policy" "write_policy_index" {
  for_each = var.enabled && var.enable_autoscaler ? toset(var.dynamodb_indexes) : toset([])

  name = format("DynamoDBWriteCapacityUtilization:%s", aws_appautoscaling_target.write_target_index[each.key].id)

  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.write_target_index[each.key].resource_id
  scalable_dimension = aws_appautoscaling_target.write_target_index[each.key].scalable_dimension
  service_namespace  = aws_appautoscaling_target.write_target_index[each.key].service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "DynamoDBWriteCapacityUtilization"
    }

    target_value = var.autoscale_write_target
  }
}
