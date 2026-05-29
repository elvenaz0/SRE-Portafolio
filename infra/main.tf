terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  access_key                  = "test"
  secret_key                  = "test"
  region                      = "us-east-1"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  endpoints {
    ec2 = "http://aws-floci-emulator:4566"
    ecs = "http://aws-floci-emulator:4566"
    iam = "http://aws-floci-emulator:4566"
  }
}

# ==========================================
# 1. CAPA DE RED (VPC y Subred)
# ==========================================
resource "aws_vpc" "red_principal" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
}

resource "aws_subnet" "subred_publica" {
  vpc_id     = aws_vpc.red_principal.id
  cidr_block = "10.0.1.0/24"
}

# ==========================================
# 2. CAPA DE ORQUESTACIÓN (ECS Fargate)
# ==========================================
resource "aws_ecs_cluster" "cluster_portafolio" {
  name = "cluster-sre"
}

# La "receta" de cómo correr tu contenedor
resource "aws_ecs_task_definition" "tarea_portafolio" {
  family                   = "portafolio-web"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 256
  memory                   = 512

  container_definitions = jsonencode([
    {
      name      = "nodo-web"
      # [EL TRUCO]: Apuntamos directo a tu imagen local
      image     = "mi-portafolio:v2-local"
      essential = true
      portMappings = [
        {
          containerPort = 8080
          hostPort      = 8080
        }
      ]
    }
  ])
}

# El servicio que mantiene el contenedor vivo
resource "aws_ecs_service" "servicio_portafolio" {
  name            = "servicio-web-sre"
  cluster         = aws_ecs_cluster.cluster_portafolio.id
  task_definition = aws_ecs_task_definition.tarea_portafolio.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = [aws_subnet.subred_publica.id]
    assign_public_ip = true
  }
}
