## main.tf - provisions the VPC + EKS cluster for the Self-Healing Deployment project
## Note: EKS cluster creation via native Terraform resources needs IAM roles + policies.
## This uses the official terraform-aws-modules for EKS/VPC to keep it simple and reliable
## (same pattern you'd see in real production repos).

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region
}

## ---------------------------
## VPC
## ---------------------------
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = "${var.project}-vpc"
  cidr = var.vpc_cidr

  azs             = var.azs
  public_subnets  = var.public_subnet_cidrs
  private_subnets = var.private_subnet_cidrs

  enable_nat_gateway   = true
  single_nat_gateway   = true      ## cost saving - 1 NAT instead of 1 per AZ
  enable_dns_hostnames = true

  ## required tags for EKS to auto-discover subnets
  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }

  tags = {
    Project = var.project
  }
}

## ---------------------------
## EKS Cluster
## ---------------------------
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.0"

  cluster_name    = var.cluster_name
  cluster_version = var.k8s_version

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.public_subnets   ## public subnets - simple setup for demo/learning

  cluster_endpoint_public_access = true

  eks_managed_node_groups = {
    default = {
      instance_types = [var.node_instance_type]
      min_size       = var.nodes_min
      max_size       = var.nodes_max
      desired_size   = var.nodes_desired

      ## Free Tier accounts often restrict non free-tier instance types -
      ## t3.micro/t2.micro is safest default; bump instance_type in tfvars if you hit
      ## "Too many pods" scheduling errors (t3.micro caps at 4 pods/node due to ENI limits).
    }
  }

  tags = {
    Project = var.project
  }
}
