variable "region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "project" {
  description = "Project name - used for tagging and naming"
  type        = string
  default     = "shd"
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
  default     = "shd-cluster"
}

variable "k8s_version" {
  description = "Kubernetes version for EKS"
  type        = string
  default     = "1.31"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "azs" {
  description = "Availability zones to spread subnets across"
  type        = list(string)
  default     = ["ap-south-1a", "ap-south-1b"]
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.101.0/24", "10.0.102.0/24"]
}

variable "node_instance_type" {
  description = "EC2 instance type for EKS worker nodes"
  type        = string
  default     = "t3.micro"     ## check free-tier-eligible types in your account before changing
}

variable "nodes_min" {
  description = "Minimum number of nodes in the node group"
  type        = number
  default     = 1
}

variable "nodes_max" {
  description = "Maximum number of nodes in the node group"
  type        = number
  default     = 4
}

variable "nodes_desired" {
  description = "Desired number of nodes in the node group"
  type        = number
  default     = 3     ## 3 recommended for t3.micro since each node only fits ~4 pods total
}
