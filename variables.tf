#Module      : LABEL
#Description : Terraform label module variables.
variable "name" {
  type        = string
  default     = ""
  description = "Name  (e.g. `app` or `cluster`)."
}

variable "environment" {
  type        = string
  default     = ""
  description = "Environment (e.g. `prod`, `dev`, `staging`)."
}

variable "repository" {
  type        = string
  default     = "https://github.com/clouddrove/terraform-aws-dynamodb"
  description = "Terraform current module repo"
}

variable "label_order" {
  type        = list(any)
  default     = []
  description = "Label order, e.g. `name`,`application`."
}

variable "managedby" {
  type        = string
  default     = "hello@clouddrove.com"
  description = "ManagedBy, eg 'CloudDrove'"
}

variable "attributes" {
  type        = list(any)
  default     = []
  description = "Additional attributes (e.g. `1`)."
}

variable "tags" {
  type        = map(any)
  default     = {}
  description = "Additional tags (e.g. map(`BusinessUnit`,`XYZ`)."
}

variable "enabled" {
  type        = bool
  default     = true
  description = "This is bool option for enable or disabled"
}

variable "autoscale_write_target" {
  type        = number
  default     = 50
  description = "The target value (in %) for DynamoDB write autoscaling"
}

variable "autoscale_read_target" {
  type        = number
  default     = 50
  description = "The target value (in %) for DynamoDB read autoscaling"
}

variable "autoscale_min_read_capacity" {
  type        = number
  default     = 5
  description = "DynamoDB autoscaling min read capacity"
}

variable "autoscale_max_read_capacity" {
  type        = number
  default     = 20
  description = "DynamoDB autoscaling max read capacity"
}

variable "autoscale_min_write_capacity" {
  type        = number
  default     = 5
  description = "DynamoDB autoscaling min write capacity"
}

variable "autoscale_max_write_capacity" {
  type        = number
  default     = 20
  description = "DynamoDB autoscaling max write capacity"
}

variable "billing_mode" {
  type        = string
  default     = "PROVISIONED"
  description = "DynamoDB Billing mode. Can be PROVISIONED or PAY_PER_REQUEST"
}

variable "enable_streams" {
  type        = bool
  default     = false
  description = "Enable DynamoDB streams"
}

variable "stream_view_type" {
  type        = string
  default     = ""
  description = "When an item in the table is modified, what information is written to the stream. Valid values are KEYS_ONLY, NEW_IMAGE, OLD_IMAGE, NEW_AND_OLD_IMAGES."
}

variable "enable_encryption" {
  type        = bool
  default     = true
  description = "Enable DynamoDB server-side encryption"
}

variable "server_side_encryption_kms_key_arn" {
  type        = string
  default     = null
  description = "The ARN of the CMK that should be used for the AWS KMS encryption. This attribute should only be specified if the key is different from the default DynamoDB CMK, alias/aws/dynamodb."
}

variable "enable_point_in_time_recovery" {
  type        = bool
  default     = true
  description = "Enable DynamoDB point in time recovery"
}

variable "deletion_protection_enabled" {
  type        = bool
  default     = false
  description = "Enable deletion protection on the table. While true, the table cannot be deleted until this is set back to false."
}

variable "hash_key" {
  type        = string
  description = "DynamoDB table Hash Key"
}

variable "hash_key_type" {
  type        = string
  default     = "S"
  description = "Hash Key type, which must be a scalar type: `S`, `N`, or `B` for (S)tring, (N)umber or (B)inary data"
}

variable "range_key" {
  type        = string
  default     = "null"
  description = "DynamoDB table Range Key"
}

variable "range_key_type" {
  type        = string
  default     = "S"
  description = "Range Key type, which must be a scalar type: `S`, `N`, or `B` for (S)tring, (N)umber or (B)inary data"
}

variable "ttl_attribute" {
  type        = string
  default     = "Expires"
  description = "DynamoDB table TTL attribute"
}

variable "ttl_enabled" {
  type        = bool
  default     = true
  description = "Set to false to disable DynamoDB table TTL"
}

variable "enable_autoscaler" {
  type        = bool
  default     = false
  description = "Flag to enable/disable DynamoDB autoscaling"
}

variable "dynamodb_attributes" {
  type = list(object({
    name = string
    type = string
  }))
  default     = []
  description = "Additional DynamoDB attributes in the form of a list of mapped values"
}

variable "global_secondary_index_map" {
  type = list(object({
    hash_key             = string
    name                 = string
    non_key_attributes   = list(string)
    projection_type      = string
    range_key            = optional(string)
    read_capacity        = optional(number)
    write_capacity       = optional(number)
    on_demand_throughput = optional(any)
    warm_throughput      = optional(any)
  }))
  default     = []
  description = "Additional global secondary indexes in the form of a list of mapped values"
}

variable "local_secondary_index_map" {
  type = list(object({
    name               = string
    non_key_attributes = list(string)
    projection_type    = string
    range_key          = string
  }))
  default     = []
  description = "Additional local secondary indexes in the form of a list of mapped values"
}

variable "replicas" {
  type        = any
  default     = []
  description = "List of regions to create replica"
}

variable "dynamodb_indexes" {
  type        = list(string)
  default     = [""]
  description = "List of DynamoDB indexes"
}

variable "create_table" {
  type        = bool
  default     = true
  description = "Controls whether the DynamoDB table and associated resources are created"
}

variable "table_class" {
  type        = string
  default     = null
  description = "Storage class of the table. Valid values are STANDARD and STANDARD_INFREQUENT_ACCESS"
}

variable "point_in_time_recovery_period_in_days" {
  type        = number
  default     = null
  description = "Number of preceding days for continuous backup retention"
}

variable "on_demand_throughput" {
  type        = any
  default     = {}
  description = "Maximum read and write request units for on-demand throughput"
}

variable "warm_throughput" {
  type        = any
  default     = {}
  description = "Warm read and write throughput for the table"
}

variable "resource_policy" {
  type        = string
  default     = null
  description = "JSON resource-based policy for the DynamoDB table"
}

variable "region" {
  type        = string
  default     = null
  description = "Region where the DynamoDB table is managed"
}

variable "timeouts" {
  type = map(string)
  default = {
    create = "10m"
    update = "60m"
    delete = "10m"
  }
  description = "Terraform resource management timeouts"
}

variable "import_table" {
  type        = any
  default     = {}
  description = "Configuration for importing S3 data into a new DynamoDB table"
}

variable "restore_date_time" {
  type        = string
  default     = null
  description = "Point-in-time recovery timestamp to restore"
}

variable "restore_source_name" {
  type        = string
  default     = null
  description = "Name of the table to restore"
}

variable "restore_source_table_arn" {
  type        = string
  default     = null
  description = "ARN of the source table for cross-region restore"
}

variable "restore_to_latest_time" {
  type        = bool
  default     = null
  description = "Restore to the most recent point-in-time recovery point"
}

variable "global_table_witness" {
  type = object({
    region_name = optional(string)
  })
  default     = null
  description = "Witness region for a Multi-Region Strong Consistency global table"
}
